#![cfg_attr(all(windows, not(debug_assertions)), windows_subsystem = "windows")]

mod core;

use core::{Backup, Configuration, Profile, SystemInfo};
use eframe::egui::{self, Align, Color32, CornerRadius, FontId, RichText, Stroke, Vec2};
use std::{path::PathBuf, sync::mpsc::{self, Receiver, TryRecvError}, thread, time::Duration};

const BG: Color32 = Color32::from_rgb(12, 14, 23);
const PANEL: Color32 = Color32::from_rgb(23, 26, 40);
const PANEL_ALT: Color32 = Color32::from_rgb(29, 33, 49);
const EDGE: Color32 = Color32::from_rgb(47, 53, 73);
const TEXT: Color32 = Color32::from_rgb(238, 241, 252);
const MUTED: Color32 = Color32::from_rgb(155, 164, 186);
const CYAN: Color32 = Color32::from_rgb(90, 233, 209);
const VIOLET: Color32 = Color32::from_rgb(152, 126, 255);
const ORANGE: Color32 = Color32::from_rgb(255, 190, 113);
const RED: Color32 = Color32::from_rgb(249, 119, 134);

#[derive(Clone, Copy, PartialEq, Eq)]
enum Page { Dashboard, Repair, Fps, Backups, Logs }

struct Snapshot {
    configs: Vec<Configuration>,
    system: SystemInfo,
}

struct RescueApp {
    page: Page,
    profile: Profile,
    configs: Vec<Configuration>,
    selected: usize,
    system: SystemInfo,
    backups: Vec<Backup>,
    logs: Vec<String>,
    diagnostic_receiver: Option<Receiver<Snapshot>>,
    busy: bool,
    cloud_off: bool,
    confirm_apply: bool,
    confirm_restore: Option<usize>,
    manual_path: String,
    last_summary: String,
}

impl RescueApp {
    fn new(cc: &eframe::CreationContext<'_>) -> Self {
        let mut visuals = egui::Visuals::dark();
        visuals.panel_fill = BG;
        visuals.window_fill = PANEL;
        visuals.extreme_bg_color = Color32::from_rgb(17, 19, 30);
        visuals.faint_bg_color = PANEL;
        visuals.widgets.noninteractive.bg_fill = PANEL;
        visuals.widgets.inactive.bg_fill = PANEL_ALT;
        visuals.widgets.hovered.bg_fill = Color32::from_rgb(49, 53, 76);
        visuals.widgets.active.bg_fill = Color32::from_rgb(59, 67, 94);
        visuals.selection.bg_fill = Color32::from_rgb(64, 105, 121);
        visuals.selection.stroke.color = CYAN;
        cc.egui_ctx.set_visuals(visuals);
        let mut style = (*cc.egui_ctx.style()).clone();
        style.spacing.item_spacing = Vec2::new(12.0, 10.0);
        style.spacing.button_padding = Vec2::new(13.0, 9.0);
        cc.egui_ctx.set_style(style);
        let mut app = Self {
            page: Page::Dashboard,
            profile: Profile::Repair,
            configs: Vec::new(),
            selected: 0,
            system: SystemInfo::default(),
            backups: core::list_backups(),
            logs: vec!["Application initialisée. Aucun réglage modifié.".into()],
            diagnostic_receiver: None,
            busy: false,
            cloud_off: false,
            confirm_apply: false,
            confirm_restore: None,
            manual_path: String::new(),
            last_summary: "Analyse initiale en cours".into(),
        };
        app.start_diagnostic();
        app
    }

    fn log(&mut self, message: impl Into<String>) {
        let msg = message.into();
        self.last_summary = msg.clone();
        self.logs.push(msg);
        if self.logs.len() > 350 { self.logs.drain(..100); }
    }

    fn start_diagnostic(&mut self) {
        if self.busy { return; }
        self.busy = true;
        self.log("Analyse du système et des fichiers Xbox PC en cours...");
        let (sender, receiver) = mpsc::channel();
        thread::spawn(move || {
            let configs = core::scan_configs();
            let system = core::inspect_system();
            let _ = sender.send(Snapshot { configs, system });
        });
        self.diagnostic_receiver = Some(receiver);
    }

    fn poll_diagnostic(&mut self, ctx: &egui::Context) {
        let event = self.diagnostic_receiver.as_ref().map(|r| r.try_recv());
        match event {
            Some(Ok(snapshot)) => {
                self.configs = snapshot.configs;
                self.system = snapshot.system;
                self.selected = self.selected.min(self.configs.len().saturating_sub(1));
                self.backups = core::list_backups();
                self.busy = false;
                self.diagnostic_receiver = None;
                let n = self.configs.len();
                if n == 0 {
                    self.log("Aucun fichier s.*cod26.txt trouvé. Lance MW4, change un réglage, ferme-le, puis actualise.");
                } else {
                    self.log(format!("{n} configuration(s) MW4 repérée(s). La plus récente est sélectionnée."));
                }
            }
            Some(Err(TryRecvError::Disconnected)) => {
                self.busy = false;
                self.diagnostic_receiver = None;
                self.log("Diagnostic interrompu de façon inattendue. Réessaie ou exporte le journal.");
            }
            Some(Err(TryRecvError::Empty)) => { ctx.request_repaint_after(Duration::from_millis(150)); }
            None => {}
        }
    }

    fn add_manual_config(&mut self) {
        let p = PathBuf::from(self.manual_path.trim().trim_matches('"'));
        match core::inspect_manual_config(p) {
            Ok(conf) => {
                self.configs.retain(|c| !c.path.to_string_lossy().eq_ignore_ascii_case(&conf.path.to_string_lossy()));
                self.configs.insert(0, conf);
                self.selected = 0;
                self.log("Configuration MW4 ajoutée manuellement et sélectionnée.");
            }
            Err(e) => self.log(format!("Sélection manuelle refusée : {e}")),
        }
    }

    fn selected_config(&self) -> Option<&Configuration> { self.configs.get(self.selected) }

    fn apply(&mut self) {
        self.confirm_apply = false;
        let Some(conf) = self.selected_config() else { self.log("Aucun fichier sélectionné : pas de modification."); return; };
        let path = conf.path.clone();
        match core::apply_profile(&path, self.profile, &self.system, self.cloud_off) {
            Ok(result) => {
                if result.changes.is_empty() && !result.cleared_read_only {
                    self.log("Aucune modification nécessaire : fichier déjà conforme au profil.");
                } else {
                    let mut summary = format!("Profil appliqué : {} option(s) modifiée(s)", result.changes.len());
                    if result.cleared_read_only { summary.push_str(" ; lecture seule supprimée"); }
                    self.log(summary);
                    for c in result.changes {
                        self.logs.push(format!("  {} : {}  →  {}", c.name, c.before, c.after));
                    }
                    if let Some(path) = result.backup { self.logs.push(format!("  Sauvegarde : {}", path.display())); }
                }
                if !result.missing_keys.is_empty() {
                    self.logs.push(format!("  Clés absentes laissées intactes : {}", result.missing_keys.join(", ")));
                }
                self.configs = core::scan_configs();
                if !self.configs.iter().any(|c| c.path == path) {
                    if let Ok(manual) = core::inspect_manual_config(path) { self.configs.insert(0, manual); self.selected = 0; }
                }
                self.backups = core::list_backups();
            }
            Err(err) => self.log(format!("Réparation annulée : {err}")),
        }
    }

    fn restore(&mut self, index: usize) {
        self.confirm_restore = None;
        let Some(backup) = self.backups.get(index).cloned() else { return; };
        match core::restore_backup(&backup) {
            Ok(()) => {
                self.log(format!("Sauvegarde restaurée : {}", backup.original.display()));
                self.configs = core::scan_configs();
                self.backups = core::list_backups();
            }
            Err(e) => self.log(format!("Restauration impossible : {e}")),
        }
    }

    fn header(&mut self, ui: &mut egui::Ui, subtitle: &str) {
        ui.horizontal(|ui| {
            ui.vertical(|ui| {
                ui.label(RichText::new("COD / RESCUE STUDIO").size(13.0).strong().color(CYAN));
                ui.label(RichText::new(subtitle).size(28.0).strong().color(TEXT));
            });
            ui.with_layout(egui::Layout::right_to_left(Align::Center), |ui| {
                if action_button(ui, if self.busy { "Analyse..." } else { "Actualiser le diagnostic" }, false).clicked() && !self.busy {
                    self.start_diagnostic();
                }
            });
        });
        ui.add_space(13.0);
    }

    fn sidebar(&mut self, ctx: &egui::Context) {
        egui::SidePanel::left("cod_rescue_nav")
            .exact_width(232.0)
            .resizable(false)
            .frame(egui::Frame::new().fill(Color32::from_rgb(17, 20, 32)).inner_margin(egui::Margin::symmetric(16, 20)))
            .show(ctx, |ui| {
                ui.vertical(|ui| {
                    ui.add_space(10.0);
                    ui.label(RichText::new("//  COD").size(30.0).strong().color(TEXT));
                    ui.label(RichText::new("RESCUE STUDIO  /  RUST").size(10.0).strong().color(CYAN));
                    ui.add_space(28.0);
                    ui.label(RichText::new("NAVIGATION").size(10.0).color(MUTED));
                    ui.add_space(9.0);
                    for (page, label) in [
                        (Page::Dashboard, "▣   Vue d'ensemble"),
                        (Page::Repair, "✦   Réparer MW4"),
                        (Page::Fps, "▥   FPS & système"),
                        (Page::Backups, "↶   Sauvegardes"),
                        (Page::Logs, "≡   Rapport & journal"),
                    ] {
                        let selected = self.page == page;
                        let b = egui::Button::new(RichText::new(label).size(14.0).color(if selected { TEXT } else { MUTED }))
                            .fill(if selected { Color32::from_rgb(50, 61, 82) } else { Color32::TRANSPARENT })
                            .stroke(Stroke::NONE)
                            .corner_radius(10);
                        if ui.add_sized([195.0, 42.0], b).clicked() { self.page = page; }
                    }
                    ui.add_space(36.0);
                    egui::Frame::new().fill(PANEL).stroke(Stroke::new(1.0, EDGE))
                        .corner_radius(12).inner_margin(egui::Margin::same(14)).show(ui, |ui| {
                        ui.label(RichText::new("TON MATÉRIEL CIBLE").color(MUTED).size(10.0));
                        ui.add_space(6.0);
                        ui.label(RichText::new("RTX 4070  ·  12 Go").color(TEXT).strong());
                        ui.label(RichText::new("Ryzen 7 5700X").color(MUTED).size(12.0));
                        ui.label(RichText::new("1440p  /  32 Go RAM").color(MUTED).size(12.0));
                    });
                    ui.add_space(13.0);
                    ui.label(RichText::new("V1.0  •  LOCAL & SANS INJECTION").color(MUTED).size(10.0));
                });
            });
    }

    fn dashboard(&mut self, ui: &mut egui::Ui) {
        self.header(ui, "Ton PC, tes réglages, tes FPS.");
        egui::Frame::new()
            .fill(Color32::from_rgb(30, 43, 61))
            .stroke(Stroke::new(1.0, Color32::from_rgb(57, 91, 104)))
            .corner_radius(18)
            .inner_margin(egui::Margin::same(22))
            .show(ui, |ui| {
                ui.label(RichText::new("MW4  •  VERSION XBOX PC / GAME PASS").size(12.0).color(CYAN).strong());
                ui.add_space(8.0);
                ui.label(RichText::new("FIN DES RÉGLAGES QUI DISPARAISSENT.").size(23.0).strong().color(TEXT));
                ui.label(RichText::new("Détection réelle des fichiers cod26, sauvegarde automatique, profils FPS ajustés et restauration en un clic.").size(14.0).color(MUTED));
                ui.add_space(14.0);
                ui.horizontal(|ui| {
                    if action_button(ui, "Réparer MW4 →", true).clicked() { self.page = Page::Repair; }
                    if action_button(ui, "Voir les performances", false).clicked() { self.page = Page::Fps; }
                });
            });
        ui.add_space(20.0);
        ui.columns(3, |columns| {
            metric(&mut columns[0], "CONFIGURATIONS", &self.configs.len().to_string(), "Fichiers MW4 identifiés", CYAN);
            metric(&mut columns[1], "SAUVEGARDES", &self.backups.len().to_string(), "Copie avant chaque édition", VIOLET);
            let (value, color) = if !self.system.process_check_ok { ("INCONNU", ORANGE) } else if self.system.game_running { ("EN COURS", RED) } else { ("FERMÉ", CYAN) };
            metric(&mut columns[2], "STATUT MW4", value, "Fermer le jeu pour réparer", color);
        });
        ui.add_space(18.0);
        ui.columns(2, |cols| {
            panel(&mut cols[0], "01 / PROBLÈME DE RÉINITIALISATION", |ui| {
                status_line(ui, "Fichier MW4 actif", if self.configs.is_empty() { "Non trouvé" } else { "Détecté" }, !self.configs.is_empty());
                status_line(ui, "Attribut lecture seule", if self.selected_config().is_some_and(|c| c.read_only) { "Présent" } else { "Absent / inconnu" }, !self.selected_config().is_some_and(|c| c.read_only));
                status_line(ui, "Blocage de sauvegarde", "Contrôlé lors de la réparation", true);
                ui.add_space(10.0);
                ui.label(RichText::new("Le logiciel ne verrouille jamais le fichier de configuration pendant que tu joues.").color(MUTED).size(12.0));
            });
            panel(&mut cols[1], "02 / TESTS PRIORITAIRES", |ui| {
                info_line(ui, "1", "NVIDIA App", "Ne pas réoptimiser MW4 automatiquement");
                info_line(ui, "2", "FPS et V-Sync", "Vérifier la limite et la fréquence écran");
                info_line(ui, "3", "DLSS et shaders", "Adapter les paramètres dans le jeu");
                ui.add_space(10.0);
                ui.label(RichText::new("Les gains de FPS dépendent de la scène, des pilotes et du mode de jeu.").color(MUTED).size(12.0));
            });
        });
        ui.add_space(18.0);
        self.notice(ui);
    }

    fn repair(&mut self, ui: &mut egui::Ui) {
        self.header(ui, "Réparation intelligente.");
        ui.label(RichText::new("Sélectionne le fichier réellement utilisé par MW4. Les autres profils et jeux ne sont jamais modifiés.").color(MUTED));
        ui.add_space(14.0);
        panel(ui, "01 / SÉLECTION DU FICHIER", |ui| {
            if self.configs.is_empty() {
                ui.label(RichText::new("Aucun fichier cod26 détecté.").color(ORANGE).strong());
                ui.label("Ouvre MW4 une fois, modifie une option graphique, quitte normalement et relance l'analyse.");
            } else {
                for (idx, config) in self.configs.iter().enumerate() {
                    let name = config.path.file_name().map(|n| n.to_string_lossy().to_string()).unwrap_or_else(|| "configuration MW4".into());
                    let is_selected = self.selected == idx;
                    if ui.selectable_label(is_selected, format!("{}  —  {}", if is_selected { "●" } else { "○" }, name)).clicked() {
                        self.selected = idx;
                    }
                    if is_selected {
                        ui.label(RichText::new(config.path.display().to_string()).color(MUTED).size(11.0));
                        if config.read_only { ui.label(RichText::new("Lecture seule détectée : la réparation la retirera après sauvegarde.").color(ORANGE)); }
                        if let Some(e) = &config.content_error { ui.label(RichText::new(e).color(RED)); }
                    }
                    ui.add_space(3.0);
                }
            }
        });
        ui.add_space(12.0);
        egui::Frame::new().fill(PANEL_ALT).corner_radius(10).inner_margin(egui::Margin::same(12)).show(ui, |ui| {
            ui.label(RichText::new("FICHIER INTROUVABLE ? SÉLECTION MANUELLE").color(MUTED).size(11.0).strong());
            ui.horizontal(|ui| {
                ui.add(egui::TextEdit::singleline(&mut self.manual_path).hint_text(r"C:\Users\...\s.1.0.cod26.txt").desired_width(330.0));
                if action_button(ui, "Ajouter le fichier", false).clicked() { self.add_manual_config(); }
            });
            if action_button(ui, "Ouvrir le dossier MW4 par défaut", false).clicked() {
                if let Err(e) = core::open_path(&core::default_players_dir()) { self.log(e); }
            }
        });
        ui.add_space(13.0);
        panel(ui, "02 / CHOISIS TON PROFIL", |ui| {
            for (p, desc) in [
                (Profile::Repair, "Conserver ta qualité actuelle. Corriger le reset, la limite FPS et V-Sync."),
                (Profile::Competitive, "Réduire les ombres et effets lourds, prioriser les FPS et la lisibilité."),
                (Profile::Balanced, "Qualité/FPS à 1440p : ombres modérées, latence basse."),
            ] {
                ui.horizontal(|ui| {
                    ui.radio_value(&mut self.profile, p, RichText::new(p.label()).strong().color(TEXT));
                });
                ui.label(RichText::new(desc).color(MUTED).size(12.0));
                ui.add_space(6.0);
            }
        });
        ui.add_space(13.0);
        panel(ui, "03 / OPTIONS AVANCÉES", |ui| {
            ui.checkbox(&mut self.cloud_off, "Désactiver la synchronisation cloud des configurations (test avancé)");
            ui.label(RichText::new("Désactivé par défaut. À essayer seulement si le reset persiste. Cela touche les réglages, pas les sauvegardes de progression.").color(MUTED).size(12.0));
            ui.add_space(7.0);
            if let Some(c) = self.selected_config() {
                ui.label(RichText::new(format!("Valeur actuelle : CapFps = {}   |   VSync = {}   |   RecommendedSet = {}",
                    value(c, "CapFps"), value(c, "VSync"), value(c, "RecommendedSet"))).color(CYAN).size(12.0));
            }
        });
        ui.add_space(18.0);
        if self.confirm_apply {
            egui::Frame::new().fill(Color32::from_rgb(55, 45, 50)).corner_radius(12).inner_margin(egui::Margin::same(14)).show(ui, |ui| {
                ui.label(RichText::new("Confirmation : MW4 doit être fermé. Une sauvegarde complète sera créée avant chaque modification.").color(TEXT));
                ui.horizontal(|ui| {
                    if action_button(ui, "Oui, appliquer ce profil", true).clicked() { self.apply(); }
                    if action_button(ui, "Annuler", false).clicked() { self.confirm_apply = false; }
                });
            });
        } else {
            let blocked = self.busy || self.configs.is_empty() || self.system.game_running || !self.system.process_check_ok;
            ui.add_enabled_ui(!blocked, |ui| {
                if action_button(ui, "SAUVEGARDER + RÉPARER MW4  →", true).clicked() {
                    self.confirm_apply = true;
                }
            });
            if blocked {
                ui.label(RichText::new("Action momentanément indisponible : analyse en cours, jeu ouvert, contrôle Windows indisponible ou configuration absente.").color(ORANGE).size(12.0));
            }
        }
        ui.add_space(14.0);
        self.notice(ui);
    }

    fn fps(&mut self, ui: &mut egui::Ui) {
        self.header(ui, "Performance & stabilité.");
        ui.columns(2, |cols| {
            panel(&mut cols[0], "CARTE GRAPHIQUE", |ui| {
                ui.label(RichText::new(&self.system.gpu).color(TEXT).size(14.0));
                ui.label(RichText::new("NVIDIA SMI : GPU / pilote / température / charge / VRAM si disponible").size(11.0).color(MUTED));
            });
            panel(&mut cols[1], "CPU & AFFICHAGE", |ui| {
                ui.label(RichText::new(&self.system.cpu).color(TEXT).size(14.0));
                ui.label(RichText::new(&self.system.display).color(CYAN).size(13.0));
            });
        });
        ui.add_space(14.0);
        panel(ui, "DIAGNOSTIC DES FPS", |ui| {
            ui.label(RichText::new("70 FPS au lieu de 250 FPS : voici ce que le logiciel peut réellement vérifier.").size(14.0).strong().color(TEXT));
            ui.add_space(8.0);
            if let Some(c) = self.selected_config() {
                for key in ["CapFps", "MaxFpsInGame", "VSync", "VSyncInMenu", "RendererWorkerCount", "VideoMemoryScaleMP", "GraphicsQuality", "NvidiaReflex", "DLSSPerfModeMP", "DLSSFrameGeneration", "Resolution", "RefreshRate"] {
                    status_line(ui, key, &value(c, key), true);
                }
            } else {
                ui.label(RichText::new("Lance MW4 et quitte-le normalement pour générer la configuration.").color(ORANGE));
            }
        });
        ui.add_space(14.0);
        panel(ui, "RÉGLAGES RECOMMANDÉS POUR LA RTX 4070", |ui| {
            info_line(ui, "01", "DLSS", "Qualité ou Équilibré à 1440p selon ta priorité.");
            info_line(ui, "02", "V-Sync", "Désactivée en jeu pour mesurer le FPS sans cap.");
            info_line(ui, "03", "NVIDIA Reflex", "Activé (tester sans Boost si instable).");
            info_line(ui, "04", "Textures", "Normales / élevées selon la mémoire utilisée.");
            info_line(ui, "05", "Ombres + terrain", "Bas pour le jeu compétitif.");
            info_line(ui, "06", "Compilation shaders", "Laisser terminer après chaque mise à jour.");
            ui.add_space(10.0);
            ui.label(RichText::new("Attention : 250 FPS en 1440p ne sont pas garantis sur un Ryzen 5700X + RTX 4070. Le programme ne fabrique pas de faux FPS.").color(ORANGE).size(12.0));
        });
        ui.add_space(14.0);
        panel(ui, "OUVRIR LES RÉGLAGES WINDOWS", |ui| {
            ui.horizontal_wrapped(|ui| {
                if action_button(ui, "Mode Jeu Windows", false).clicked() { self.open_setting("ms-settings:gaming-gamemode"); }
                if action_button(ui, "Fréquence de l'écran", false).clicked() { self.open_setting("ms-settings:display-advanced"); }
                if action_button(ui, "Paramètres graphiques", false).clicked() { self.open_setting("ms-settings:display-advancedgraphics"); }
            });
            ui.label(RichText::new("Régler la fréquence d'écran et l'optimisation NVIDIA n'est pas automatisé : l'outil évite les changements système destructifs.").color(MUTED).size(12.0));
            ui.add_space(8.0);
            ui.label(RichText::new(format!("Plan d'alimentation : {}", self.system.power)).color(MUTED).size(12.0));
        });
    }

    fn open_setting(&mut self, uri: &str) {
        if let Err(e) = core::open_settings(uri) { self.log(e); }
    }

    fn backups(&mut self, ui: &mut egui::Ui) {
        self.header(ui, "Tu gardes toujours le contrôle.");
        ui.label(RichText::new("Chaque modification sauvegarde le fichier d'origine dans AppData. La restauration réalise aussi sa propre sauvegarde.").color(MUTED));
        ui.add_space(12.0);
        if self.backups.is_empty() {
            panel(ui, "AUCUNE SAUVEGARDE", |ui| { ui.label("Applique un profil de réparation pour en créer une automatiquement."); });
        } else {
            let copies = self.backups.clone();
            for (index, rec) in copies.iter().enumerate().take(40) {
                panel(ui, &format!("COPIE DE SÉCURITÉ #{}", self.backups.len() - index), |ui| {
                    ui.label(RichText::new(rec.original.display().to_string()).size(12.0).color(TEXT));
                    ui.label(RichText::new(rec.backup.display().to_string()).size(11.0).color(MUTED));
                    ui.horizontal(|ui| {
                        if self.confirm_restore == Some(index) {
                            ui.label(RichText::new("Confirmer la restauration ?").color(ORANGE));
                            if action_button(ui, "Confirmer", true).clicked() { self.restore(index); }
                            if action_button(ui, "Annuler", false).clicked() { self.confirm_restore = None; }
                        } else if action_button(ui, "Restaurer cette version", false).clicked() {
                            self.confirm_restore = Some(index);
                        }
                    });
                });
                ui.add_space(8.0);
            }
        }
        ui.add_space(12.0);
        if action_button(ui, "Ouvrir les sauvegardes dans l'Explorateur", false).clicked() {
            if let Err(e) = core::open_path(&core::app_dir().join("backups")) { self.log(e); }
        }
    }

    fn journal(&mut self, ui: &mut egui::Ui) {
        self.header(ui, "Un diagnostic transparent.");
        if action_button(ui, "Enregistrer le rapport sur le PC", true).clicked() {
            match core::save_report(&self.configs, &self.system, &self.logs) {
                Ok(path) => {
                    self.log(format!("Rapport enregistré : {}", path.display()));
                    let _ = core::open_path(&path);
                }
                Err(e) => self.log(format!("Erreur d'export : {e}")),
            }
        }
        ui.add_space(14.0);
        panel(ui, "JOURNAL LOCAL — AUCUNE TÉLÉMÉTRIE", |ui| {
            egui::ScrollArea::vertical().max_height(440.0).stick_to_bottom(true).show(ui, |ui| {
                for line in &self.logs {
                    ui.label(RichText::new(line).font(FontId::monospace(12.0)).color(if line.contains("impossible") || line.contains("annulée") { RED } else { MUTED }));
                }
            });
        });
        ui.add_space(10.0);
        self.notice(ui);
    }

    fn notice(&self, ui: &mut egui::Ui) {
        egui::Frame::new().fill(PANEL).stroke(Stroke::new(1.0, EDGE)).corner_radius(10)
            .inner_margin(egui::Margin::same(12)).show(ui, |ui| {
                ui.label(RichText::new(format!("DERNIÈRE ACTION   •   {}", self.last_summary)).color(MUTED).size(12.0));
            });
    }
}

impl eframe::App for RescueApp {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        self.poll_diagnostic(ctx);
        self.sidebar(ctx);
        egui::CentralPanel::default().frame(egui::Frame::new().fill(BG).inner_margin(egui::Margin::symmetric(28, 22))).show(ctx, |ui| {
            egui::ScrollArea::vertical().auto_shrink([false, false]).show(ui, |ui| {
                ui.set_min_width((ui.available_width() - 3.0).max(0.0));
                match self.page {
                    Page::Dashboard => self.dashboard(ui),
                    Page::Repair => self.repair(ui),
                    Page::Fps => self.fps(ui),
                    Page::Backups => self.backups(ui),
                    Page::Logs => self.journal(ui),
                }
                ui.add_space(30.0);
            });
        });
    }
}

fn value(config: &Configuration, key: &str) -> String {
    config.settings.get(key).cloned().unwrap_or_else(|| "non présent".into())
}

fn action_button(ui: &mut egui::Ui, text: &str, primary: bool) -> egui::Response {
    let (fill, stroke, color) = if primary {
        (CYAN, Stroke::NONE, Color32::from_rgb(12, 24, 31))
    } else {
        (PANEL_ALT, Stroke::new(1.0, EDGE), TEXT)
    };
    ui.add(egui::Button::new(RichText::new(text).size(13.0).strong().color(color))
        .fill(fill).stroke(stroke).corner_radius(10).min_size(Vec2::new(130.0, 35.0)))
}

fn panel(ui: &mut egui::Ui, name: &str, body: impl FnOnce(&mut egui::Ui)) {
    egui::Frame::new().fill(PANEL).stroke(Stroke::new(1.0, EDGE))
        .corner_radius(14).inner_margin(egui::Margin::same(17)).show(ui, |ui| {
            ui.set_width(ui.available_width());
            ui.label(RichText::new(name).color(VIOLET).size(11.0).strong());
            ui.add_space(8.0);
            body(ui);
        });
}

fn metric(ui: &mut egui::Ui, title: &str, value: &str, detail: &str, accent: Color32) {
    egui::Frame::new().fill(PANEL).stroke(Stroke::new(1.0, EDGE))
        .corner_radius(14).inner_margin(egui::Margin::same(16)).show(ui, |ui| {
            ui.set_width(ui.available_width());
            ui.label(RichText::new(title).color(MUTED).size(11.0).strong());
            ui.add_space(3.0);
            ui.label(RichText::new(value).color(accent).size(27.0).strong());
            ui.label(RichText::new(detail).color(MUTED).size(11.0));
        });
}

fn status_line(ui: &mut egui::Ui, name: &str, value: &str, positive: bool) {
    ui.horizontal(|ui| {
        ui.label(RichText::new(name).color(MUTED).size(12.0));
        ui.with_layout(egui::Layout::right_to_left(Align::Center), |ui| {
            ui.label(RichText::new(value).color(if positive { CYAN } else { ORANGE }).size(12.0).strong());
        });
    });
    ui.separator();
}

fn info_line(ui: &mut egui::Ui, index: &str, title: &str, description: &str) {
    ui.horizontal(|ui| {
        ui.label(RichText::new(index).color(CYAN).strong().size(12.0));
        ui.vertical(|ui| {
            ui.label(RichText::new(title).color(TEXT).strong().size(12.0));
            ui.label(RichText::new(description).color(MUTED).size(11.0));
        });
    });
    ui.add_space(3.0);
}

fn main() -> eframe::Result<()> {
    std::panic::set_hook(Box::new(|info| {
        use std::io::Write;
        let dir = core::app_dir();
        let _ = std::fs::create_dir_all(&dir);
        if let Ok(mut f) = std::fs::OpenOptions::new().create(true).append(true).open(dir.join("crash.log")) {
            let _ = writeln!(f, "Panic : {info}");
        }
    }));
    let native_options = eframe::NativeOptions {
        viewport: egui::ViewportBuilder::default()
            .with_title("COD Rescue Studio — Rust")
            .with_inner_size([1130.0, 780.0])
            .with_min_inner_size([920.0, 610.0]),
        ..Default::default()
    };
    eframe::run_native("COD Rescue Studio", native_options, Box::new(|cc| Ok(Box::new(RescueApp::new(cc)))))
}