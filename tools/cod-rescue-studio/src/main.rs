#![cfg_attr(all(windows, not(debug_assertions)), windows_subsystem = "windows")]
mod core;
use core::{Backup, Configuration, Profile, SystemInfo, Persistence, SmartPlan};
use eframe::egui::{self, Align, Color32, RichText, Stroke, Vec2};
use std::{path::{Path, PathBuf}, process::Command, sync::mpsc::{self, Receiver, TryRecvError}, thread, time::Duration};

const BG: Color32 = Color32::from_rgb(9, 12, 19);
const SIDE: Color32 = Color32::from_rgb(14, 18, 28);
const CARD: Color32 = Color32::from_rgb(20, 26, 38);
const CARD_LIGHT: Color32 = Color32::from_rgb(28, 36, 52);
const BORDER: Color32 = Color32::from_rgb(44, 53, 70);
const WHITE: Color32 = Color32::from_rgb(247, 249, 253);
const MUTED: Color32 = Color32::from_rgb(151, 164, 183);
const ACCENT: Color32 = Color32::from_rgb(92, 228, 213);
const BLUE: Color32 = Color32::from_rgb(118, 167, 255);
const AMBER: Color32 = Color32::from_rgb(255, 190, 118);
const RED: Color32 = Color32::from_rgb(255, 115, 134);

#[derive(Clone, Copy, PartialEq, Eq)]
enum View { Home, Optimizer, Nvidia, Backups, Benchmark }
struct Snapshot { system: SystemInfo, configs: Vec<Configuration> }

struct App {
    view: View,
    configs: Vec<Configuration>,
    selected: usize,
    profile: Profile,
    system: SystemInfo,
    backups: Vec<Backup>,
    rx: Option<Receiver<Snapshot>>,
    scanning: bool,
    cap: bool,
    target_fps: u32,
    dlss: bool,
    cpu_workers: bool,
    cloud_off: bool,
    confirm_apply: bool,
    confirm_restore: Option<usize>,
    manual_file: String,
    nvidia_export: Option<PathBuf>,
    nvidia_confirmed: bool,
    before_fps: String,
    after_fps: String,
    logs: Vec<String>,
    message: String,
}

impl App {
    fn new(cc: &eframe::CreationContext<'_>) -> Self {
        let mut visuals = egui::Visuals::dark();
        visuals.panel_fill = BG;
        visuals.window_fill = CARD;
        visuals.extreme_bg_color = SIDE;
        visuals.faint_bg_color = CARD;
        visuals.widgets.noninteractive.bg_fill = CARD;
        visuals.widgets.inactive.bg_fill = CARD_LIGHT;
        visuals.widgets.hovered.bg_fill = Color32::from_rgb(45, 59, 76);
        visuals.widgets.active.bg_fill = Color32::from_rgb(55, 74, 91);
        visuals.widgets.inactive.corner_radius = egui::CornerRadius::same(9);
        visuals.widgets.hovered.corner_radius = egui::CornerRadius::same(9);
        visuals.selection.bg_fill = Color32::from_rgb(33, 100, 103);
        visuals.selection.stroke.color = ACCENT;
        cc.egui_ctx.set_visuals(visuals);
        let mut style = (*cc.egui_ctx.style()).clone();
        style.spacing.item_spacing = Vec2::new(10.0, 9.0);
        style.spacing.button_padding = Vec2::new(13.0, 9.0);
        style.spacing.interact_size.y = 31.0;
        cc.egui_ctx.set_style(style);
        // Use the Windows UI font, without redistributing any font file.
        #[cfg(windows)]
        if let Ok(bytes) = std::fs::read(r"C:\Windows\Fonts\segoeui.ttf") {
            let mut fonts = egui::FontDefinitions::default();
            fonts.font_data.insert("SegoeUI".into(), egui::FontData::from_owned(bytes).into());
            if let Some(f) = fonts.families.get_mut(&egui::FontFamily::Proportional) { f.insert(0, "SegoeUI".into()); }
            cc.egui_ctx.set_fonts(fonts);
        }
        let mut app = Self {
            view: View::Home, configs: Vec::new(), selected: 0, profile: Profile::Balanced,
            system: SystemInfo::default(), backups: core::list_backups(), rx: None, scanning: false,
            cap: false, target_fps: 250, dlss: true, cpu_workers: false, cloud_off: false,
            confirm_apply: false, confirm_restore: None, manual_file: String::new(),
            nvidia_export: None, nvidia_confirmed: false, before_fps: "70".into(), after_fps: String::new(),
            logs: vec!["Démarrage local. Aucune modification appliquée.".into()],
            message: "Analyse matérielle en cours…".into(),
        };
        app.scan(); app
    }

    fn log(&mut self, line: impl Into<String>) {
        self.message = line.into(); self.logs.push(self.message.clone());
        if self.logs.len() > 350 { self.logs.drain(..self.logs.len() - 350); }
    }
    fn scan(&mut self) {
        if self.scanning { return; }
        self.scanning = true;
        let (tx, rx) = mpsc::channel(); self.rx = Some(rx);
        thread::spawn(move || { let _ = tx.send(Snapshot { system: core::inspect_system(), configs: core::scan_configs() }); });
    }
    fn poll(&mut self, ctx: &egui::Context) {
        let result = self.rx.as_ref().map(|r| r.try_recv());
        match result {
            Some(Ok(s)) => {
                let selected_path = self.selected_config().map(|c| c.path.clone());
                self.system = s.system; self.configs = s.configs;
                self.selected = selected_path.and_then(|p| self.configs.iter().position(|c| c.path == p)).unwrap_or(0);
                self.backups = core::list_backups(); self.scanning = false; self.rx = None;
                self.log(format!("Diagnostic terminé · {} fichier(s) MW4", self.configs.len()));
            }
            Some(Err(TryRecvError::Disconnected)) => { self.scanning = false; self.rx = None; self.log("Analyse interrompue ; relance-la."); }
            Some(Err(TryRecvError::Empty)) => { ctx.request_repaint_after(Duration::from_millis(150)); }
            None => {}
        }
    }
    fn selected_config(&self) -> Option<&Configuration> { self.configs.get(self.selected) }
    fn plan(&self) -> Result<SmartPlan, String> {
        let cfg = self.selected_config().ok_or("Fichier MW4 absent. Ouvre le jeu une fois puis ferme-le.")?;
        core::smart_plan(&cfg.path, self.profile, &self.system.gpu, self.cap, self.target_fps, self.cloud_off,
                         self.cpu_workers && self.system.cpu.to_ascii_lowercase().contains("5700x"), self.dlss)
    }
    fn apply(&mut self) {
        self.confirm_apply = false;
        match self.plan().and_then(|p| core::apply_verified(&p)) {
            Ok((backup, info)) => {
                self.log(format!("{info} · sauvegarde : {}", backup.display())); self.backups = core::list_backups(); self.scan();
            }
            Err(e) => self.log(format!("Réparation non effectuée : {e}")),
        }
    }
    fn restore(&mut self, i: usize) {
        self.confirm_restore = None;
        if let Some(b) = self.backups.get(i).cloned() {
            match core::restore_backup(&b) {
                Ok(()) => { self.log("Sauvegarde MW4 restaurée. Un contrôle après ouverture du jeu reste conseillé."); self.scan(); }
                Err(e) => self.log(format!("Restauration échouée : {e}")),
            }
        }
    }
    fn open_nvidia(&mut self) {
        let mut attempts = Vec::new();
        for path in [
            r"C:\Program Files\NVIDIA Corporation\NVIDIA app\CEF\NVIDIA app.exe",
            r"C:\Program Files\NVIDIA Corporation\NVIDIA app\NVIDIA app.exe",
            r"C:\Program Files (x86)\NVIDIA Corporation\NvNode\NVIDIA Web Helper.exe",
        ] {
            let p = Path::new(path);
            if p.exists() && !path.contains("Web Helper") {
                match Command::new(p).spawn() { Ok(_) => return, Err(e) => attempts.push(format!("{} : {e}", p.display())) }
            }
        }
        self.log(if attempts.is_empty() { "NVIDIA App non localisée automatiquement. Ouvre-la via le menu Démarrer.".into() }
                 else { attempts.join("\n") });
    }

    fn side(&mut self, ctx: &egui::Context) {
        egui::SidePanel::left("nav").exact_width(232.0).resizable(false)
            .frame(egui::Frame::new().fill(SIDE).inner_margin(egui::Margin::symmetric(19, 24)))
            .show(ctx, |ui| {
                ui.horizontal(|ui| {
                    egui::Frame::new().fill(ACCENT).corner_radius(10).inner_margin(egui::Margin::symmetric(11, 8)).show(ui, |ui| {
                        ui.label(RichText::new("C/").size(21.0).color(BG).strong());
                    });
                    ui.vertical(|ui| {
                        ui.label(RichText::new("COD RESCUE").size(16.0).strong().color(WHITE));
                        ui.label(RichText::new("STUDIO  /  2.0").size(10.0).strong().color(ACCENT));
                    });
                });
                ui.add_space(33.0);
                ui.label(RichText::new("CENTRE DE CONTRÔLE").size(10.0).strong().color(MUTED));
                ui.add_space(9.0);
                for (v, name) in [
                    (View::Home,"  ◈   Accueil"), (View::Optimizer,"  ◉   Optimisation MW4"),
                    (View::Nvidia,"  ◈   NVIDIA & Windows"), (View::Backups,"  ◷   Sauvegardes"),
                    (View::Benchmark,"  ▤   Benchmark & journal")
                ] {
                    let active = self.view == v;
                    let label = RichText::new(name).size(14.0).strong().color(if active { BG } else { MUTED });
                    let b = egui::Button::new(label).fill(if active { ACCENT } else { Color32::TRANSPARENT })
                        .stroke(Stroke::NONE).corner_radius(10);
                    if ui.add_sized([193.0, 41.0], b).clicked() { self.view = v; self.confirm_apply = false; }
                    ui.add_space(2.0);
                }
                ui.add_space(37.0);
                card(ui,"TON PC",|ui| {
                    ui.label(RichText::new("RTX 4070 / 12 GO").color(WHITE).size(14.0).strong());
                    ui.label(RichText::new("Ryzen 7 5700X").color(MUTED).size(12.0));
                    ui.label(RichText::new("1440p · Xbox PC").color(MUTED).size(12.0));
                });
                ui.add_space(8.0);
                ui.label(RichText::new("Aucun injecteur · Pas de tweak anti-cheat").color(MUTED).size(10.0));
            });
    }

    fn top(&mut self, ui: &mut egui::Ui, section: &str, subtitle: &str) {
        ui.horizontal(|ui| {
            ui.vertical(|ui| {
                ui.label(RichText::new(section.to_ascii_uppercase()).color(ACCENT).size(11.0).strong());
                ui.label(RichText::new(subtitle).color(WHITE).size(28.0).strong());
            });
            ui.with_layout(egui::Layout::right_to_left(Align::Center), |ui| {
                if ui.add(button(if self.scanning { "Analyse…" } else { "↻  Analyser mon PC" }, false)).clicked() && !self.scanning { self.scan(); }
            });
        });
        ui.add_space(13.0);
    }

    fn hero(&mut self, ui: &mut egui::Ui) {
        egui::Frame::new().fill(Color32::from_rgb(22, 38, 51)).stroke(Stroke::new(1.0, Color32::from_rgb(46, 89, 92)))
            .corner_radius(22).inner_margin(egui::Margin::same(27)).show(ui, |ui| {
                ui.set_width(ui.available_width());
                ui.label(RichText::new("  MW4  /  XBOX PC  /  WINDOWS 11  ").size(11.0).strong().color(ACCENT));
                ui.add_space(7.0);
                ui.label(RichText::new("Des FPS qui tiennent.").color(WHITE).size(33.0).strong());
                ui.label(RichText::new("Des réglages qui restent.").color(WHITE).size(33.0).strong());
                ui.add_space(7.0);
                ui.label(RichText::new("Diagnostic réel · profil adapté · sauvegarde vérifiée · contrôle après le jeu")
                    .color(Color32::from_rgb(186, 208, 222)).size(13.0));
                ui.add_space(17.0);
                ui.horizontal(|ui| {
                    if ui.add(button("Optimiser mes réglages   →", true)).clicked() { self.view = View::Optimizer; }
                    if ui.add(button("Sauvegardes", false)).clicked() { self.view = View::Backups; }
                });
                ui.add_space(7.0);
            });
    }

    fn home(&mut self, ui: &mut egui::Ui) {
        self.top(ui, "Dashboard", "Tableau de bord");
        self.hero(ui);
        ui.add_space(18.0);
        ui.columns(3, |cols| {
            stat(&mut cols[0], "FICHIERS MW4", &self.configs.len().to_string(), "configurations trouvées", ACCENT);
            stat(&mut cols[1], "SAUVEGARDES", &self.backups.len().to_string(), "restauration possible", BLUE);
            let (s,c) = if !self.system.process_check_ok { ("INCONNU", AMBER) }
                else if self.system.game_running { ("OUVERT", RED) } else { ("FERMÉ", ACCENT) };
            stat(&mut cols[2], "STATUT JEU", s, "fermer avant application", c);
        });
        ui.add_space(15.0);
        ui.columns(2, |cols| {
            card(&mut cols[0], "PERSISTANCE DE TES RÉGLAGES", |ui| {
                if let Some(c) = self.selected_config() {
                    let (p, msg) = core::persistence(&c.path);
                    let color = match p { Persistence::Stable => ACCENT, Persistence::NeverApplied => BLUE, _ => RED };
                    ui.label(RichText::new(match p { Persistence::Stable => "ENREGISTRÉS", Persistence::NeverApplied => "PAS ENCORE VÉRIFIÉS", _ => "À VÉRIFIER" }).size(17.0).strong().color(color));
                    ui.label(RichText::new(msg).color(MUTED).size(12.0));
                    ui.add_space(7.0);
                    if ui.add(button("Vérifier après une partie", false)).clicked() { self.scan(); }
                } else {
                    ui.label(RichText::new("Aucun fichier cod26 détecté").color(AMBER).strong());
                    ui.label(RichText::new("Lance MW4 une fois, modifie une option puis quitte normalement.").color(MUTED).size(12.0));
                }
            });
            card(&mut cols[1], "PERFORMANCE & ENVIRONNEMENT", |ui| {
                line(ui, "Carte graphique", &shorten(&self.system.gpu, 62));
                line(ui, "Affichage", &self.system.display);
                line(ui, "Sauvegarde NVIDIA", if self.nvidia_export.is_some() { "Export effectuée" } else { "À effectuer" });
                ui.add_space(6.0);
                if ui.add(button("Contrôler NVIDIA   →", false)).clicked() { self.view = View::Nvidia; }
            });
        });
        ui.add_space(17.0);
        card(ui, "LE PARCOURS CONSEILLÉ", |ui| {
            ui.columns(3, |cols| {
                step(&mut cols[0], "01", "Diagnostiquer", "Repérer le fichier cod26 réellement utilisé.");
                step(&mut cols[1], "02", "Appliquer", "Comparer les valeurs, sauvegarder, vérifier l'écriture.");
                step(&mut cols[2], "03", "Mesurer", "Tester en jeu et contrôler si MW4 a réécrit le profil.");
            });
        });
    }

    fn optimizer(&mut self, ui: &mut egui::Ui) {
        self.top(ui, "Graphics optimizer", "Réparation & réglages MW4");
        ui.label(RichText::new("Choisis un profil, prévisualise les changements exacts et valide seulement quand MW4 est fermé.").color(MUTED));
        ui.add_space(11.0);
        card(ui, "01  /  CONFIGURATION ACTIVE", |ui| {
            if self.configs.is_empty() {
                ui.label(RichText::new("Aucun fichier MW4 trouvé. Ouvre le jeu, change un réglage puis ferme-le.").color(AMBER));
            } else {
                for (i,cfg) in self.configs.iter().enumerate() {
                    let name = cfg.path.to_string_lossy();
                    if ui.selectable_label(i == self.selected, format!("{}  {}", if i==self.selected { "●" } else { "○" }, name)).clicked() { self.selected=i; self.confirm_apply=false; }
                }
                if let Some(cfg) = self.selected_config() {
                    if cfg.read_only { ui.label(RichText::new("Lecture seule détectée : sa suppression sera précédée d'une sauvegarde.").color(AMBER)); }
                }
            }
            ui.horizontal(|ui| {
                ui.add(egui::TextEdit::singleline(&mut self.manual_file).hint_text(r"C:\Users\...\s.1.0.cod26.txt").desired_width(390.0));
                if ui.add(button("Ajouter un fichier", false)).clicked() {
                    match core::inspect_manual_config(PathBuf::from(self.manual_file.trim_matches('"'))) {
                        Ok(c) => { self.configs.retain(|p| p.path != c.path); self.configs.insert(0,c); self.selected=0; self.log("Fichier MW4 ajouté."); }
                        Err(e) => self.log(format!("Fichier refusé : {e}")),
                    }
                }
            });
        });
        ui.add_space(13.0);
        card(ui, "02  /  PROFIL D'OPTIMISATION", |ui| {
            ui.columns(3, |cols| {
                profile_pick(&mut cols[0], &mut self.profile, Profile::Repair, "STABILITÉ", "Réparer le reset / FPS cap");
                profile_pick(&mut cols[1], &mut self.profile, Profile::Balanced, "1440P FLUIDE", "Qualité/FPS · recommandé");
                profile_pick(&mut cols[2], &mut self.profile, Profile::Competitive, "FPS MAX", "Réduire les effets coûteux");
            });
            ui.add_space(8.0);
            ui.horizontal_wrapped(|ui| {
                ui.checkbox(&mut self.cap, "Limiter les FPS");
                if self.cap { ui.add(egui::Slider::new(&mut self.target_fps, 60..=300).text("FPS cible")); }
                ui.checkbox(&mut self.dlss, "DLSS adaptatif (RTX)");
            });
            ui.horizontal_wrapped(|ui| {
                ui.checkbox(&mut self.cpu_workers, "Tester 7 workers pour Ryzen 5700X");
                ui.checkbox(&mut self.cloud_off, "Test avancé : désactiver sync cloud MW4");
            });
            ui.label(RichText::new("La synchronisation cloud reste active par défaut. L'option workers ne s'applique que si ton CPU est détecté comme 5700X.").color(MUTED).size(11.0));
        });
        ui.add_space(13.0);
        let plan = self.plan();
        card(ui, "03  /  APERÇU AVANT ÉCRITURE", |ui| {
            match &plan {
                Ok(plan) => {
                    ui.horizontal(|ui| {
                        ui.label(RichText::new(format!("{} changement(s) proposé(s)", plan.changes.len())).size(15.0).strong().color(ACCENT));
                        ui.label(RichText::new(format!("{} option(s) ignorée(s) / incompatibles", plan.skipped.len())).size(12.0).color(MUTED));
                    });
                    ui.separator();
                    egui::ScrollArea::vertical().max_height(280.0).show(ui, |ui| {
                        if plan.changes.is_empty() { ui.label(RichText::new("Aucune modification nécessaire selon ce profil.").color(MUTED)); }
                        for c in &plan.changes {
                            ui.horizontal(|ui| {
                                ui.add_sized([176.0, 20.0], egui::Label::new(RichText::new(&c.name).color(WHITE).size(12.0).strong()));
                                ui.add_sized([150.0, 20.0], egui::Label::new(RichText::new(shorten(&c.before, 25)).color(MUTED).size(12.0)));
                                ui.label(RichText::new("→").color(ACCENT));
                                ui.label(RichText::new(&c.after).color(ACCENT).size(12.0).strong());
                            }); ui.separator();
                        }
                    });
                    if !plan.skipped.is_empty() {
                        egui::CollapsingHeader::new("Options absentes ou non prises en charge (préservées)").show(ui, |ui| {
                            for msg in &plan.skipped { ui.label(RichText::new(msg).size(11.0).color(MUTED)); }
                        });
                    }
                }
                Err(e) => { ui.label(RichText::new(e).color(AMBER)); }
            }
        });
        ui.add_space(14.0);
        if self.confirm_apply {
            card(ui, "CONFIRMATION DE SÉCURITÉ", |ui| {
                ui.label(RichText::new("Le fichier actuel sera sauvegardé, modifié puis relu pour vérifier l'écriture. MW4 doit être fermé.").color(WHITE));
                ui.horizontal(|ui| {
                    if ui.add(button("Confirmer la sauvegarde + optimisation", true)).clicked() { self.apply(); }
                    if ui.add(button("Annuler", false)).clicked() { self.confirm_apply=false; }
                });
            });
        } else {
            let blocked = self.scanning || self.system.game_running || !self.system.process_check_ok || plan.is_err();
            ui.add_enabled_ui(!blocked, |ui| {
                if ui.add(button("SAUVEGARDER + APPLIQUER LE PROFIL   →", true)).clicked() { self.confirm_apply=true; }
            });
            if blocked { ui.label(RichText::new("Action verrouillée : jeu ouvert, contrôle du processus indisponible ou fichier non reconnu.").color(AMBER).size(12.0)); }
        }
    }

    fn nvidia(&mut self, ui: &mut egui::Ui) {
        self.top(ui, "Driver control", "NVIDIA & Windows");
        ui.label(RichText::new("Séparer les paramètres du jeu, le profil du pilote et l'optimisation automatique NVIDIA App.").color(MUTED));
        ui.add_space(12.0);
        card(ui,"01  /  SAUVEGARDE DU PILOTE NVIDIA",|ui| {
            ui.label(RichText::new("Export NVAPI DRS officiel des profils NVIDIA existants.").color(WHITE).strong());
            ui.label(RichText::new("Cette sauvegarde contient les profils du pilote (globaux et jeux), pas les préférences internes de NVIDIA App. Aucun réglage NVIDIA n'est modifié automatiquement.").color(MUTED).size(12.0));
            ui.add_space(8.0);
            if ui.add(button("Exporter mes profils NVIDIA", true)).clicked() {
                match core::backup_nvidia_profiles() {
                    Ok(path) => { self.nvidia_export=Some(path.clone()); self.log(format!("Profils NVIDIA exportés et fichier vérifié : {}",path.display())); }
                    Err(e) => self.log(format!("Export NVIDIA non confirmé : {e}")),
                }
            }
            if let Some(p) = &self.nvidia_export { ui.label(RichText::new(format!("Sauvegarde confirmée : {}",p.display())).color(ACCENT).size(11.0)); }
        });
        ui.add_space(12.0);
        card(ui,"02  /  ARRÊTER LES RÉINITIALISATIONS",|ui| {
            ui.label(RichText::new("Dans NVIDIA App > Paramètres > Fonctionnalités > Jeux et applications :").color(WHITE));
            ui.add_space(6.0);
            ui.label(RichText::new("Désactive « Optimiser automatiquement les nouveaux jeux et applications ».").color(ACCENT).size(14.0).strong());
            ui.label(RichText::new("Dans Graphiques > MW4, n'appuie pas sur « Optimiser » si tu veux conserver le profil personnalisé.").color(MUTED));
            ui.add_space(8.0);
            ui.horizontal(|ui| {
                if ui.add(button("Ouvrir NVIDIA App", false)).clicked() { self.open_nvidia(); }
                ui.checkbox(&mut self.nvidia_confirmed, "Je l'ai désactivé manuellement");
            });
            ui.label(RichText::new("Ce témoin confirme uniquement ton action, il ne lit pas le bouton NVIDIA App.").color(MUTED).size(11.0));
        });
        ui.add_space(12.0);
        card(ui,"03  /  VÉRIFIER LES GOULOTS D'ÉTRANGLEMENT",|ui| {
            line(ui, "GPU + pilote", &shorten(&self.system.gpu, 90));
            line(ui, "CPU", &self.system.cpu);
            line(ui, "Écran", &self.system.display);
            line(ui, "Alimentation", &shorten(&self.system.power, 92));
            ui.add_space(8.0);
            ui.horizontal_wrapped(|ui| {
                if ui.add(button("Fréquence écran", false)).clicked() { self.open_windows("ms-settings:display-advanced"); }
                if ui.add(button("Mode jeu Windows", false)).clicked() { self.open_windows("ms-settings:gaming-gamemode"); }
                if ui.add(button("Préférences GPU", false)).clicked() { self.open_windows("ms-settings:display-advancedgraphics"); }
            });
            ui.add_space(5.0);
            ui.label(RichText::new("Dans MW4 : terminer les shaders ; vérifier DLSS, Reflex et l'échelle de rendu. L'application n'applique ni OC, ni réglage global risqué, ni contournement anti-cheat.").color(MUTED).size(12.0));
        });
    }
    fn open_windows(&mut self, uri: &str) { if let Err(e) = core::open_settings(uri) { self.log(e); } }

    fn backups(&mut self, ui: &mut egui::Ui) {
        self.top(ui,"Safe restore", "Sauvegardes & intégrité");
        ui.label(RichText::new("Chaque modification de la configuration crée une copie avant écriture. La restauration sauvegarde aussi l'état actuel.").color(MUTED));
        ui.add_space(12.0);
        card(ui,"SAUVEGARDE MANUELLE IMMÉDIATE",|ui| {
            if ui.add(button("Créer un point de restauration MW4", true)).clicked() {
                if let Some(path) = self.selected_config().map(|c| c.path.clone()) {
                    match core::manual_snapshot(&path) {
                        Ok(p) => { self.backups = core::list_backups(); self.log(format!("Copie vérifiée : {}",p.display())); }
                        Err(e) => self.log(format!("Sauvegarde refusée : {e}")),
                    }
                } else { self.log("Aucun fichier MW4 sélectionné."); }
            }
            if ui.add(button("Ouvrir le dossier des sauvegardes", false)).clicked() {
                if let Err(e) = core::open_path(&core::app_dir().join("backups")) { self.log(e); }
            }
        });
        ui.add_space(12.0);
        let backups = self.backups.clone();
        for (i, b) in backups.iter().enumerate().take(30) {
            card(ui, &format!("COPIE MW4  /  {:02}", backups.len()-i), |ui| {
                ui.label(RichText::new(shorten(&b.original.to_string_lossy(),100)).color(WHITE).size(12.0));
                ui.label(RichText::new(shorten(&b.backup.to_string_lossy(),100)).color(MUTED).size(11.0));
                ui.horizontal(|ui| {
                    if self.confirm_restore == Some(i) {
                        ui.label(RichText::new("Restaurer ce fichier ?").color(AMBER));
                        if ui.add(button("Confirmer", true)).clicked() { self.restore(i); }
                        if ui.add(button("Annuler", false)).clicked() { self.confirm_restore=None; }
                    } else if ui.add(button("Restaurer cette copie", false)).clicked() { self.confirm_restore=Some(i); }
                });
            });
            ui.add_space(7.0);
        }
        if backups.is_empty() { ui.label(RichText::new("Aucune sauvegarde disponible. Utilise le bouton ci-dessus avant le premier test.").color(AMBER)); }
    }

    fn benchmark(&mut self, ui: &mut egui::Ui) {
        self.top(ui, "Performance lab", "Benchmarks & journal");
        card(ui,"TEST AVANT / APRÈS",|ui| {
            ui.label(RichText::new("Teste la même scène ou le benchmark MW4, avant et après optimisation.").color(MUTED));
            ui.horizontal(|ui| {
                ui.label("FPS moyens avant"); ui.add(egui::TextEdit::singleline(&mut self.before_fps).desired_width(90.0));
                ui.label("FPS moyens après"); ui.add(egui::TextEdit::singleline(&mut self.after_fps).desired_width(90.0));
            });
            if let (Ok(b),Ok(a)) = (self.before_fps.parse::<f64>(), self.after_fps.parse::<f64>()) {
                if b > 0.0 && b < 1000.0 && a >= 0.0 && a < 1000.0 {
                    let pct=(a-b)/b*100.0;
                    ui.label(RichText::new(format!("{:+.1}% de FPS moyens · {} → {} FPS (mesures renseignées)",pct,b,a))
                        .size(22.0).strong().color(if pct>=0.0 { ACCENT } else { RED }));
                }
            }
            ui.label(RichText::new("Le programme ne mesure pas lui-même les images produites par MW4 : aucune estimation n'est présentée comme une mesure réelle.").color(MUTED).size(11.0));
        });
        ui.add_space(12.0);
        card(ui,"RAPPORT DE DIAGNOSTIC",|ui| {
            if ui.add(button("Enregistrer le rapport Windows",true)).clicked() {
                match core::save_report(&self.configs,&self.system,&self.logs) {
                    Ok(p) => { self.log(format!("Rapport enregistré : {}",p.display())); let _=core::open_path(&p); }
                    Err(e) => self.log(format!("Rapport refusé : {e}")),
                }
            }
            ui.add_space(7.0);
            egui::ScrollArea::vertical().max_height(350.0).stick_to_bottom(true).show(ui,|ui| {
                for msg in &self.logs { ui.label(RichText::new(msg).monospace().color(if msg.contains("échoué")||msg.contains("refus") { RED } else { MUTED }).size(12.0)); }
            });
        });
    }
}

impl eframe::App for App {
    fn update(&mut self, ctx: &egui::Context, _: &mut eframe::Frame) {
        self.poll(ctx);
        self.side(ctx);
        egui::CentralPanel::default().frame(egui::Frame::new().fill(BG).inner_margin(egui::Margin::symmetric(26, 20))).show(ctx, |ui| {
            egui::ScrollArea::vertical().auto_shrink([false,false]).show(ui, |ui| {
                ui.set_min_width((ui.available_width()-4.0).max(0.0));
                match self.view {
                    View::Home => self.home(ui), View::Optimizer => self.optimizer(ui),
                    View::Nvidia => self.nvidia(ui), View::Backups => self.backups(ui), View::Benchmark => self.benchmark(ui),
                }
                ui.add_space(22.0);
                egui::Frame::new().fill(SIDE).corner_radius(10).inner_margin(egui::Margin::symmetric(14, 10)).show(ui, |ui| {
                    ui.label(RichText::new(format!("●   {}",shorten(&self.message, 140))).color(MUTED).size(11.0));
                });
            });
        });
    }
}

fn shorten(s: &str, n: usize) -> String { if s.chars().count()>n { format!("{}…",s.chars().take(n).collect::<String>()) } else { s.to_owned() } }
fn button(s: &str, primary: bool) -> egui::Button<'_> {
    egui::Button::new(RichText::new(s).strong().size(13.0).color(if primary { BG } else { WHITE }))
        .fill(if primary { ACCENT } else { CARD_LIGHT })
        .stroke(if primary { Stroke::NONE } else { Stroke::new(1.0,BORDER) })
        .corner_radius(9).min_size(Vec2::new(135.0,34.0))
}
fn card(ui: &mut egui::Ui, name: &str, f: impl FnOnce(&mut egui::Ui)) {
    egui::Frame::new().fill(CARD).stroke(Stroke::new(1.0,BORDER)).corner_radius(15).inner_margin(egui::Margin::same(17)).show(ui,|ui|{
        ui.set_width(ui.available_width());
        ui.label(RichText::new(name).color(BLUE).strong().size(11.0));ui.add_space(8.0);f(ui);
    });
}
fn stat(ui: &mut egui::Ui, heading: &str, number: &str, details: &str, tint: Color32) {
    card(ui,heading,|ui|{
        ui.label(RichText::new(number).size(28.0).strong().color(tint));
        ui.label(RichText::new(details).size(11.0).color(MUTED));
    });
}
fn line(ui: &mut egui::Ui, label: &str, value: &str) {
    ui.horizontal_wrapped(|ui| { ui.label(RichText::new(label).color(MUTED).size(12.0)); ui.label(RichText::new(value).color(WHITE).size(12.0).strong()); });ui.separator();
}
fn step(ui: &mut egui::Ui, id: &str, title: &str, sub: &str) {
    ui.label(RichText::new(id).color(ACCENT).strong().size(22.0));
    ui.label(RichText::new(title).color(WHITE).size(14.0).strong());
    ui.label(RichText::new(sub).color(MUTED).size(11.0));
}
fn profile_pick(ui: &mut egui::Ui, profile: &mut Profile, which: Profile, title: &str, sub: &str) {
    let chosen=*profile==which;
    egui::Frame::new().fill(if chosen { Color32::from_rgb(30, 70, 72) } else { CARD_LIGHT })
        .stroke(Stroke::new(1.0,if chosen { ACCENT } else { BORDER }))
        .corner_radius(12).inner_margin(egui::Margin::same(12)).show(ui,|ui|{
            ui.set_width(ui.available_width());
            if ui.radio(chosen,RichText::new(title).color(WHITE).strong().size(12.0)).clicked() { *profile=which; }
            ui.label(RichText::new(sub).color(MUTED).size(11.0));
        });
}

fn main() -> eframe::Result<()> {
    std::panic::set_hook(Box::new(|err| {
        let dir=core::app_dir();let _=std::fs::create_dir_all(&dir);
        let _=std::fs::write(dir.join("last-crash.txt"),format!("COD Rescue Studio V2 crash: {err}"));
    }));
    let opts=eframe::NativeOptions {
        viewport:egui::ViewportBuilder::default().with_title("COD RESCUE / STUDIO 2.0")
            .with_inner_size([1240.0,850.0]).with_min_inner_size([1000.0,680.0]),
        ..Default::default()
    };
    eframe::run_native("COD Rescue Studio 2.0",opts,Box::new(|cc|Ok(Box::new(App::new(cc)))))
}