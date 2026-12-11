// Six tiles next to Riptide's real live ghost. The original bottom panel remains underneath.
void vi57DrawCatalog() {
    const float x=.022f,y=.12f,w=.34f,h=.63f;
    ui::rect(x,y,w,h,0x101822ED);
    ui::rect(x,y,w,.004f,ui::accent());
    ui::text("VI HOME STUDIO / CATALOGUE",x+.014f,y+.023f,.019f,0xE2F8F3FF,0);
    if(g_mode==kEdit) {
        ui::text("RENOVATION TEMPORAIRE",x+.014f,y+.067f,.018f,0xFFFFFFFF,0);
        ui::text("Vise un meuble connu. B / Suppr : masquer.",x+.014f,y+.12f,.013f,0xC2D4DFFF,0);
        ui::text("U / RB+X : restaurer le dernier meuble.",x+.014f,y+.16f,.013f,0xC2D4DFFF,0);
        ui::text(util::fmt("Meubles masques : %d / 24",int(vi57Hidden.size())),x+.014f,y+.22f,.016f,0xFFFFFFFF,0);
        ui::text("Quitter le builder restaure les meubles masques.",x+.014f,y+.27f,.012f,0xC2D4DFFF,0);
        ui::text("Murs, terrain et batiments proteges.",x+.014f,y+.31f,.012f,0xC2D4DFFF,0);
        return;
    }
    const auto& cat=g_cat[g_mode]; if(cat.empty()) return;
    const auto& shelf=cat[size_t(g_shelf[g_mode])];
    const int selected=g_item[g_mode]; const int start=(selected/6)*6;
    ui::text(util::fmt("%s  %d/%d",shelf.name.c_str(),selected+1,int(shelf.items.size())),x+.014f,y+.067f,.016f,0xFFFFFFFF,0);
    for(int i=0;i<6 && start+i<int(shelf.items.size());++i) {
        const auto& item=shelf.items[size_t(start+i)];
        const float tx=x+.012f+(i%2)*.159f,ty=y+.108f+(i/2)*.145f;
        ui::rect(tx,ty,.151f,.134f,start+i==selected?0x355D66FF:0x223142FF);
        if(start+i==selected) ui::rect(tx,ty,.151f,.003f,ui::accent());
        int tex=vi57Texture(item.second);
        if(tex>=0) vi57Image(tex,tx+.012f,ty+.009f,.127f,.083f);
        else {
            ui::text(start+i==selected?"APERCU EN JEU":"IMAGE NON FOURNIE",tx+.0755f,ty+.044f,.0105f,0xB9CDD6FF,1);
            ui::text(util::fmt("%02d",start+i+1),tx+.0755f,ty+.069f,.015f,0xE2F8F3FF,1);
        }
        ui::text(vi57Label(item.first),tx+.0755f,ty+.113f,.0105f,0xFFFFFFFF,1);
    }
    ui::text("LB/RB : objet | L3 : categorie | A : placer",x+.014f,y+.558f,.012f,0xD5E6EEFF,0);
    ui::text("LB+X : copier | RB+X : annuler | Y : mode",x+.014f,y+.592f,.012f,0xD5E6EEFF,0);
}
