//! The minstd generator of `spec/prng.md`.

pub const M: u64 = 2_147_483_647;

pub struct Minstd(u64);

impl Minstd {
    pub fn new(seed: u64) -> Self {
        assert!((1..M).contains(&seed), "minstd seed out of range: {seed}");
        Self(seed)
    }

    pub fn next_value(&mut self) -> u64 {
        self.0 = self.0 * 48_271 % M;
        self.0
    }

    pub fn below(&mut self, k: u64) -> u64 {
        self.next_value() % k
    }
}

#[cfg(test)]
mod tests {
    use super::Minstd;

    #[test]
    fn matches_the_spec_vectors() {
        let mut g = Minstd::new(1);
        let got: Vec<u64> = (0..5).map(|_| g.next_value()).collect();
        assert_eq!(got, [48271, 182605794, 1291394886, 1914720637, 2078669041]);
        let mut g = Minstd::new(2_147_483_646);
        let got: Vec<u64> = (0..3).map(|_| g.next_value()).collect();
        assert_eq!(got, [2147435376, 1964877853, 856088761]);
    }
}
