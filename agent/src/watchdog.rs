use std::sync::mpsc::{RecvTimeoutError, Sender, channel};
use std::thread;
use std::time::Duration;

/// Expires once it hasn't been fed for a while.
pub struct Watchdog(Sender<()>);

impl Watchdog {
    pub fn start(limit: Duration, expire: impl FnOnce() + Send + 'static) -> Watchdog {
        let (sender, fed) = channel();
        thread::spawn(move || {
            loop {
                match fed.recv_timeout(limit) {
                    Ok(()) => {}
                    Err(RecvTimeoutError::Timeout) => return expire(),
                    Err(RecvTimeoutError::Disconnected) => return,
                }
            }
        });
        Watchdog(sender)
    }

    pub fn feed(&self) {
        let _ = self.0.send(());
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::time::Instant;

    #[test]
    fn expires_once_it_is_no_longer_fed() {
        let limit = Duration::from_millis(500);
        let (sender, expired) = channel();
        let watchdog = Watchdog::start(limit, move || sender.send(Instant::now()).unwrap());

        for _ in 0..10 {
            thread::sleep(limit / 5);
            watchdog.feed();
        }
        let last_fed = Instant::now();

        let expired = expired.recv_timeout(Duration::from_secs(10)).unwrap();
        assert!(expired > last_fed);
    }
}
