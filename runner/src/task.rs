//! Tasks: `tasks/<id>/task.toml`, their scales and expected answers.

use std::collections::BTreeMap;
use std::fs;
use std::path::{Path, PathBuf};

use serde::Deserialize;

#[derive(Debug, Deserialize)]
#[serde(rename_all = "kebab-case")]
pub struct Task {
    pub id: String,
    pub class: String,
    pub title: String,
    #[serde(default)]
    pub source: String,
    pub generator: String,
    #[serde(default)]
    pub fast_same_as_idiomatic: Vec<String>,
    pub scales: BTreeMap<String, toml::Table>,
    #[serde(skip)]
    pub dir: PathBuf,
}

impl Task {
    pub fn is_threaded(&self) -> bool {
        self.class == "mt"
    }

    pub fn input_path(&self, root: &Path, scale: &str) -> PathBuf {
        if scale == "local" {
            root.join("inputs/local").join(format!("{}.txt", self.id))
        } else {
            root.join("inputs/gen")
                .join(format!("{}.{scale}.txt", self.id))
        }
    }

    /// Expected answers per scale from `expected.toml`, if present.
    pub fn expected(&self) -> BTreeMap<String, String> {
        let path = self.dir.join("expected.toml");
        let Ok(text) = fs::read_to_string(path) else {
            return BTreeMap::new();
        };
        toml::from_str(&text).unwrap_or_default()
    }
}

pub fn load_all(root: &Path) -> Result<Vec<Task>, String> {
    let mut tasks = Vec::new();
    let dir = root.join("tasks");
    let entries = fs::read_dir(&dir).map_err(|e| format!("{}: {e}", dir.display()))?;
    for entry in entries.flatten() {
        let path = entry.path().join("task.toml");
        if !path.exists() {
            continue;
        }
        let text = fs::read_to_string(&path).map_err(|e| format!("{}: {e}", path.display()))?;
        let mut task: Task =
            toml::from_str(&text).map_err(|e| format!("{}: {e}", path.display()))?;
        task.dir = entry.path();
        tasks.push(task);
    }
    tasks.sort_by(|a, b| a.id.cmp(&b.id));
    Ok(tasks)
}
