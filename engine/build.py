# SPDX-License-Identifier: GPL-3.0-or-later
from pathlib import Path
src=Path('upstream/crates/larp-gpu/src/pipeline/make.rs')
s=src.read_text(encoding='utf8')
before="let work = Work::for_worker(worker, cap, req_cap, bulk);"
if s.count(before)!=1: raise SystemExit('Unexpected upstream scheduler')
s=s.replace(before,'''// VI Studio beta. Never delay requested work or change the startup pool.
        let work = if !bulk && worker > 0 && worker < cap {
            Work::for_worker(worker, vi_background_cap(cap), req_cap, false)
        } else {
            Work::for_worker(worker, cap, req_cap, bulk)
        };''')
src.write_text(s+'\n'+Path('engine/adaptive.rs').read_text(encoding='utf8'),encoding='utf8')
