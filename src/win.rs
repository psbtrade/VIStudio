use super::*;
use tao::{
    event::{Event, WindowEvent},
    event_loop::{ControlFlow, EventLoop},
    platform::windows::WindowExtWindows,
    window::WindowBuilder,
};
use windows_sys::Win32::{
    Foundation::{BOOL, HWND, LPARAM, RECT},
    UI::WindowsAndMessaging::*,
};
// Native window and taskbar identity: draw a compact VI monogram with no external assets.
fn studio_icon() -> R<tao::window::Icon> {
    const W: usize = 64;
    let mut rgba = vec![0u8; W * W * 4];
    for y in 0..W {
        for x in 0..W {
            let i = (y * W + x) * 4;
            let inside = (x > 3 && x < 60 && y > 3 && y < 60)
                && !((x < 10 || x > 53) && (y < 10 || y > 53));
            let (r, g, b, a) = if inside {
                if x * 2 > y + 34 { (222, 86, 145, 255) } else { (85, 39, 114, 255) }
            } else {
                (0, 0, 0, 0)
            };
            rgba[i..i+4].copy_from_slice(&[r, g, b, a]);
        }
    }
    const V: [u8; 7] = [0b10001,0b10001,0b10001,0b10001,0b01010,0b01010,0b00100];
    const I: [u8; 7] = [0b11111,0b00100,0b00100,0b00100,0b00100,0b00100,0b11111];
    for (glyph, left) in [(V, 12usize), (I, 37usize)] {
        for (row, bits) in glyph.iter().enumerate() {
            for column in 0..5usize {
                if (*bits & (1u8 << (4-column))) != 0 {
                    for dy in 0..4usize {
                        for dx in 0..4usize {
                            let x = left + column*4 + dx;
                            let y = 18 + row*4 + dy;
                            let idx = (y*W+x)*4;
                            rgba[idx..idx+4].copy_from_slice(&[255,255,255,255]);
                        }
                    }
                }
            }
        }
    }
    Ok(tao::window::Icon::from_rgba(rgba, W as u32, W as u32)?)
}
pub fn run(srv: Server, mut app: App, url: String, key: String, host: String) -> R<()> {
    let el = EventLoop::new();
    let window = WindowBuilder::new()
        .with_window_icon(Some(studio_icon()?))
        .with_title("VI Studio   /   Windows")
        .with_inner_size(tao::dpi::LogicalSize::new(1360., 858.))
        .with_min_inner_size(tao::dpi::LogicalSize::new(950., 670.))
        .build(&el)?;
    app.handle = window.hwnd();
    let h = host.clone();
    let job = std::thread::spawn(move || {
        let _ = serve(srv, app, key, host);
    });
    let web = wry::WebViewBuilder::new()
        .with_url(&url)
        .with_navigation_handler(move |s| s.starts_with(&format!("http://{h}/")))
        .with_new_window_req_handler(|_, _| wry::NewWindowResponse::Deny)
        .build(&window)?;
    el.run(move |e, _, flow| {
        *flow = ControlFlow::WaitUntil(Instant::now() + Duration::from_millis(300));
        let _ = (&web, &window);
        if let Event::WindowEvent {
            event: WindowEvent::CloseRequested,
            ..
        } = e
        {
            QUIT.store(true, Ordering::SeqCst);
            *flow = ControlFlow::WaitUntil(Instant::now() + Duration::from_millis(100));
        }
        if QUIT.load(Ordering::SeqCst) {
            *flow = if job.is_finished() {
                ControlFlow::Exit
            } else {
                ControlFlow::WaitUntil(Instant::now() + Duration::from_millis(100))
            }
        }
    })
}
struct Find {
    pid: u32,
    hwnd: HWND,
}
unsafe extern "system" fn find(hwnd: HWND, ctx: LPARAM) -> BOOL {
    let f = &mut *(ctx as *mut Find);
    let mut pid = 0;
    GetWindowThreadProcessId(hwnd, &mut pid);
    if pid == f.pid && IsWindowVisible(hwnd) != 0 && GetWindow(hwnd, GW_OWNER).is_null() {
        let mut r: RECT = std::mem::zeroed();
        GetWindowRect(hwnd, &mut r);
        if r.right - r.left > 400 && r.bottom - r.top > 280 {
            f.hwnd = hwnd;
            return 0;
        }
    }
    1
}
pub fn attach(app: &mut App) -> R<()> {
    let child = app.game.as_mut().ok_or("Lanceur absent")?;
    let mut f = Find {
        pid: child.id(),
        hwnd: std::ptr::null_mut(),
    };
    for _ in 0..110 {
        if child.try_wait()?.is_some() || QUIT.load(Ordering::SeqCst) {
            break;
        }
        unsafe {
            EnumWindows(Some(find), &mut f as *mut _ as isize);
        }
        if !f.hwnd.is_null() {
            break;
        }
        std::thread::sleep(Duration::from_millis(100));
    }
    if f.hwnd.is_null() {
        return Err(
            "Fenêtre du lanceur incompatible ou déjà ouverte. Ferme-la avant de réessayer.".into(),
        );
    }
    unsafe {
        let h = f.hwnd;
        let parent = app.handle as HWND;
        let style = GetWindowLongW(h, GWL_STYLE) as u32;
        SetWindowLongW(
            h,
            GWL_STYLE,
            ((style & !(WS_POPUP | WS_CAPTION | WS_THICKFRAME | WS_SYSMENU))
                | WS_CHILD
                | WS_CLIPSIBLINGS) as i32,
        );
        SetParent(h, parent);
        if GetParent(h) != parent {
            SetWindowLongW(h, GWL_STYLE, style as i32);
            PostMessageW(h, WM_CLOSE, 0, 0);
            return Err("Windows a refusé la vue intégrée. Vérifie que les deux logiciels ont les mêmes droits.".into());
        }
        app.overlay = false;
        app.dock = h as isize;
        fit(app);
    }
    Ok(())
}
pub fn fit(app: &mut App) {
    unsafe {
        let h = app.dock as HWND;
        if h.is_null() {
            return;
        }
        let mut pid = 0;
        GetWindowThreadProcessId(h, &mut pid);
        if Some(pid) != app.game.as_ref().map(Child::id) || GetParent(h) != app.handle as HWND {
            app.overlay = false;
            app.dock = 0;
            return;
        }
        let mut r: RECT = std::mem::zeroed();
        if app.overlay {
            if IsWindowVisible(h) != 0 {
                ShowWindowAsync(h, SW_HIDE);
            }
            return;
        }
        GetClientRect(app.handle as HWND, &mut r);
        let top = (r.bottom / 9).max(80);
        SetWindowPos(
            h,
            HWND_TOP,
            12,
            top,
            r.right - 24,
            r.bottom - top - 12,
            SWP_SHOWWINDOW | SWP_NOACTIVATE | SWP_FRAMECHANGED,
        );
    }
}
pub fn close(app: &mut App) {
    fit(app);
    if app.dock != 0 {
        unsafe {
            PostMessageW(app.dock as HWND, WM_CLOSE, 0, 0);
        }
    }
}

#[test]
#[ignore = "requires an interactive Windows desktop"]
fn native_overlay() {
    use std::os::windows::process::CommandExt;
    struct Fixture(Option<Child>);
    impl Drop for Fixture {
        fn drop(&mut self) {
            if let Some(mut f) = self.0.take() {
                let _ = f.kill();
                let _ = f.wait();
            }
        }
    }
    fn fixture() -> Fixture {
        let c = Command::new("powershell.exe")
            .args([
                "-STA",
                "-NoProfile",
                "-NonInteractive",
                "-Command",
                r#"
                Add-Type -AssemblyName System.Windows.Forms
                $form = New-Object Windows.Forms.Form
                $form.Width=980
                $form.Height=680
                $form.Text='VI Studio integration test'
                $timer=New-Object Windows.Forms.Timer
                $timer.Interval=60000
                $timer.Add_Tick({$form.Close()})
                $timer.Start()
                [Windows.Forms.Application]::Run($form)
            "#,
            ])
            .creation_flags(0x08000000)
            .spawn()
            .unwrap();
        Fixture(Some(c))
    }
    fn wait(mut check: impl FnMut() -> bool) {
        for _ in 0..180 {
            if check() {
                return;
            }
            std::thread::sleep(Duration::from_millis(75));
        }
        panic!("Windows fixture timed out");
    }
    let parent = fixture();
    let mut host = Find {
        pid: parent.0.as_ref().unwrap().id(),
        hwnd: std::ptr::null_mut(),
    };
    wait(|| unsafe {
        EnumWindows(Some(find), &mut host as *mut Find as isize);
        !host.hwnd.is_null()
    });
    let mut app = App {
        handle: host.hwnd as isize,
        ..Default::default()
    };
    if let Some(root) = env::var_os("VI_TEST_VODKA") {
        assert_eq!(env::var("GITHUB_ACTIONS").unwrap(), "true");
        let root = PathBuf::from(root);
        assert!(root.starts_with(env::var_os("RUNNER_TEMP").unwrap()));
        assert!(!root.join("launcher-config.json").exists());
        assert!(!root.join("data/7952987A/saves").exists());
        app.dir = root.join("studio");
        fs::create_dir(&app.dir).unwrap();
        app.v = json!({});
        fs::write(root.join("vodka-portable.txt"), []).unwrap();
        profiles::new_install(&root).unwrap();
        setup::select(&mut app, "vodka", root.join("vodka.exe")).unwrap();
        let data = root.join("data/7952987A/saves");
        assert_eq!(file(&profiles::read(&app).unwrap(), "save"), data);
        assert!(!maintenance::ready(&app.v, "vodka"));
        app.act(json!({"action":"native"})).unwrap();
        std::thread::sleep(Duration::from_secs(2));
        assert!(data.is_dir());
        println!("Official Vodka launcher 0.7.6, portable first story path OK");
    } else {
        app.game = fixture().0.take();
        attach(&mut app).unwrap();
    }
    let h = app.dock as HWND;
    assert!(!h.is_null());
    assert_eq!(unsafe { GetParent(h) }, host.hwnd);
    assert_ne!(unsafe { IsWindowVisible(h) }, 0);
    app.act(json!({"action":"overlay","visible":true})).unwrap();
    wait(|| unsafe { IsWindowVisible(h) == 0 });
    assert!(alive(&mut app.game).unwrap());
    app.act(json!({"action":"overlay","visible":false}))
        .unwrap();
    wait(|| unsafe { IsWindowVisible(h) != 0 });
    assert_eq!(app.dock as HWND, h);
    assert_eq!(unsafe { GetParent(h) }, host.hwnd);
    app.act(json!({"action":"undock"})).unwrap();
    wait(|| !alive(&mut app.game).unwrap());
    fit(&mut app);
    assert_eq!(app.dock, 0);
    println!("Win32 attach, hide, restore the same child and close OK");
}
