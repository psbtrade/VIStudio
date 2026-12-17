// SPDX-License-Identifier: GPL-3.0-or-later
// VI Studio beta, modified 2026-12-17. This code runs inside Vodka's GPU pipeline scheduler.
fn vi_cap(previous: usize, cap: usize, sample: Option<(u64,u64)>) -> usize {
    let Some((commit, physical)) = sample else { return cap };
    let free = commit.min(physical);
    // Leave headroom for the game's streaming allocator. Resume in stages.
    let budget = if free < (3 << 30) || (previous == 1 && free < (4 << 30)) {
        1
    } else if free < (5 << 30) || (previous <= 2 && free < (6 << 30)) {
        2
    } else { cap };
    cap.min(budget).max(1)
}

fn vi_background_cap(cap: usize) -> usize {
    static ENABLED: OnceLock<bool> = OnceLock::new();
    if cap < 2 || !*ENABLED.get_or_init(|| std::env::var("VI_STUDIO_ADAPTIVE").as_deref()==Ok("1")) {
        return cap;
    }
    // Called with QUEUE held. Avoid extra locks and per-pipeline Windows queries.
    std::thread_local! {
        static LAST: std::cell::Cell<Option<(Instant, usize)>> = const { std::cell::Cell::new(None) };
    }
    LAST.with(|last| {
        let old = last.get();
        if let Some((at, n)) = old && at.elapsed() < Duration::from_millis(250) { return n; }
        let limit = vi_cap(old.map_or(cap, |x| x.1), cap, avail_memory_headroom());
        last.set(Some((Instant::now(),limit)));
        limit
    })
}

#[test]
fn vi_studio_pressure() {
    let gb=1u64<<30;
    assert_eq!(vi_cap(4,4,Some((gb,8*gb))),1);
    assert_eq!(vi_cap(4,4,Some((9*gb,gb))),1);
    assert_eq!(vi_cap(1,4,Some((3*gb,7*gb))),1);
    assert_eq!(vi_cap(1,4,Some((4*gb,7*gb))),2);
    assert_eq!(vi_cap(2,4,Some((5*gb,8*gb))),2);
    assert_eq!(vi_cap(2,4,Some((6*gb,8*gb))),4);
    assert_eq!(vi_cap(1,1,Some((8*gb,8*gb))),1);
    assert_eq!(vi_cap(1,4,None),4);
    assert!(matches!(Work::for_worker(0,1,4,false),Work::Any));
    assert!(matches!(Work::for_worker(2,1,4,false),Work::Requested));
}
