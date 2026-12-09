//! Runs one process and measures it: wall time, user+sys CPU of that child
//! alone (`wait4` on Unix, `GetProcessTimes` on Windows) and peak memory.

use std::io::Read;
use std::process::{Command, Stdio};
use std::sync::mpsc;
use std::thread;
use std::time::{Duration, Instant};

#[derive(Debug, Clone, serde::Serialize)]
pub struct Sample {
    pub wall_ms: f64,
    pub cpu_ms: f64,
    pub max_rss_kib: u64,
    /// Windows accounts CPU time in coarse ticks.
    pub cpu_coarse: bool,
}

pub enum Outcome {
    Exited {
        code: i32,
        stdout: String,
        stderr: String,
        sample: Sample,
    },
    TimedOut,
    SpawnFailed(String),
}

pub fn run(mut cmd: Command, timeout: Duration) -> Outcome {
    cmd.stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped());
    let started = Instant::now();
    let mut child = match cmd.spawn() {
        Ok(child) => child,
        Err(e) => return Outcome::SpawnFailed(e.to_string()),
    };
    let stdout = drain(child.stdout.take());
    let stderr = drain(child.stderr.take());
    let (done_tx, done_rx) = mpsc::channel::<()>();
    let pid = child.id();
    let watchdog = thread::spawn(move || {
        if done_rx.recv_timeout(timeout).is_err() {
            kill(pid);
            return true;
        }
        false
    });
    let waited = wait(&mut child);
    let wall_ms = started.elapsed().as_secs_f64() * 1e3;
    let _ = done_tx.send(());
    let timed_out = watchdog.join().unwrap_or(false);
    let stdout = stdout.join().unwrap_or_default();
    let stderr = stderr.join().unwrap_or_default();
    if timed_out {
        return Outcome::TimedOut;
    }
    match waited {
        Ok((code, cpu_ms, max_rss_kib, cpu_coarse)) => Outcome::Exited {
            code,
            stdout,
            stderr,
            sample: Sample {
                wall_ms,
                cpu_ms,
                max_rss_kib,
                cpu_coarse,
            },
        },
        Err(e) => Outcome::SpawnFailed(e),
    }
}

fn drain<R: Read + Send + 'static>(pipe: Option<R>) -> thread::JoinHandle<String> {
    thread::spawn(move || {
        let mut text = String::new();
        if let Some(mut pipe) = pipe {
            let _ = pipe.read_to_string(&mut text);
        }
        text
    })
}

#[cfg(unix)]
fn kill(pid: u32) {
    // SAFETY: sending a signal to a child we spawned and have not reaped yet.
    unsafe {
        libc::kill(pid as libc::pid_t, libc::SIGKILL);
    }
}

#[cfg(unix)]
fn wait(child: &mut std::process::Child) -> Result<(i32, f64, u64, bool), String> {
    let mut status = 0;
    // SAFETY: zeroed rusage is a valid output buffer for wait4.
    let mut usage: libc::rusage = unsafe { std::mem::zeroed() };
    // SAFETY: waits for our own child; reaps it exactly once.
    let pid = unsafe { libc::wait4(child.id() as libc::pid_t, &mut status, 0, &mut usage) };
    if pid < 0 {
        return Err(std::io::Error::last_os_error().to_string());
    }
    let ms = |t: libc::timeval| t.tv_sec as f64 * 1e3 + t.tv_usec as f64 / 1e3;
    let cpu_ms = ms(usage.ru_utime) + ms(usage.ru_stime);
    // Linux reports KiB, macOS bytes.
    let max_rss_kib = if cfg!(target_os = "macos") {
        usage.ru_maxrss as u64 / 1024
    } else {
        usage.ru_maxrss as u64
    };
    let code = if libc::WIFEXITED(status) {
        libc::WEXITSTATUS(status)
    } else {
        -1
    };
    Ok((code, cpu_ms, max_rss_kib, false))
}

#[cfg(windows)]
fn kill(pid: u32) {
    use windows_sys::Win32::Foundation::CloseHandle;
    use windows_sys::Win32::System::Threading::{OpenProcess, PROCESS_TERMINATE, TerminateProcess};
    // SAFETY: plain Win32 calls on a pid we spawned.
    unsafe {
        let handle = OpenProcess(PROCESS_TERMINATE, 0, pid);
        if !handle.is_null() {
            TerminateProcess(handle, 1);
            CloseHandle(handle);
        }
    }
}

#[cfg(windows)]
fn wait(child: &mut std::process::Child) -> Result<(i32, f64, u64, bool), String> {
    use std::os::windows::io::AsRawHandle;
    use windows_sys::Win32::Foundation::FILETIME;
    use windows_sys::Win32::System::ProcessStatus::{
        GetProcessMemoryInfo, PROCESS_MEMORY_COUNTERS,
    };
    use windows_sys::Win32::System::Threading::GetProcessTimes;
    let status = child.wait().map_err(|e| e.to_string())?;
    let handle = child.as_raw_handle();
    let zero = FILETIME {
        dwLowDateTime: 0,
        dwHighDateTime: 0,
    };
    let (mut created, mut exited, mut kernel, mut user) = (zero, zero, zero, zero);
    let mut mem: PROCESS_MEMORY_COUNTERS = unsafe { std::mem::zeroed() };
    // SAFETY: the handle stays valid until `child` is dropped.
    unsafe {
        GetProcessTimes(handle, &mut created, &mut exited, &mut kernel, &mut user);
        GetProcessMemoryInfo(
            handle,
            &mut mem,
            std::mem::size_of::<PROCESS_MEMORY_COUNTERS>() as u32,
        );
    }
    let ticks =
        |t: FILETIME| ((t.dwHighDateTime as u64) << 32 | t.dwLowDateTime as u64) as f64 / 1e4;
    let cpu_ms = ticks(kernel) + ticks(user);
    Ok((
        status.code().unwrap_or(-1),
        cpu_ms,
        mem.PeakWorkingSetSize as u64 / 1024,
        true,
    ))
}
