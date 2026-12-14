// VI Home Studio patch for Riptide 1.5.6, included inside builder's anonymous namespace.
// Original Riptide MIT; no game data bundled. Native previews remain Riptide's own.
struct VI57Model { uint64_t key; const char* name; int category; };
static const VI57Model vi57Models[] = {
#include "vi57_models.inc"
};
static const char* const vi57Categories[] = {"Canapes", "Fauteuils", "Tables", "Chambre", "Salle de bain", "Jardin & spa natif", "Eclairage", "Sport & tech", "Decoration", "Terrasse"};
static const VI57Model* vi57Find(uint64_t key) {
    for (const auto& m : vi57Models) if (m.key == key) return &m;
    return nullptr;
}
static std::string vi57Label(const std::string& raw) {
    std::string s = raw;
    if (s.compare(0,8,"prop_am_")==0) s.erase(0,8);
    for (char& c : s) if(c=='_') c=' ';
    return util::utf8Prefix(s, 28);
}
static void vi57Shelves(std::vector<objects::Shelf>& shelves) {
    std::vector<objects::Shelf> sorted;
    for (int c=0;c<10;++c) {
        objects::Shelf sh{vi57Categories[c], {}};
        for (const auto& m:vi57Models) if(m.category==c) sh.items.push_back({m.name,m.key});
        if(!sh.items.empty()) sorted.push_back(std::move(sh));
    }
    sorted.insert(sorted.end(),shelves.begin(),shelves.end());
    shelves.swap(sorted);
}
// Absolute image paths prevent ambiguity between bin/ and mods/. Bounded texture loads per session.
static std::vector<std::pair<uint64_t,int>> vi57Textures;
static int vi57Loads=0;
static int vi57Texture(uint64_t key) {
    for (const auto& p:vi57Textures) if(p.first==key) return p.second;
    if (!vi57Find(key) || vi57Loads>=48) return -1;
    wchar_t file[40]{};
    swprintf_s(file,40,L"%016llX.png",(unsigned long long)key);
    const std::wstring path=util::dataDir()+L"thumbnails\\"+file;
    int tex=-1;
    DWORD a=GetFileAttributesW(path.c_str());
    if(a!=INVALID_FILE_ATTRIBUTES && !(a & (FILE_ATTRIBUTE_DIRECTORY|FILE_ATTRIBUTE_REPARSE_POINT))) {
        char utf8[4096]{};
        if(WideCharToMultiByte(CP_UTF8,0,path.c_str(),-1,utf8,sizeof(utf8),nullptr,nullptr)>0) {
            HMODULE hook=GetModuleHandleW(L"ViceHook.dll");
            using Load=int(*)(const char*);
            auto load=hook?reinterpret_cast<Load>(GetProcAddress(hook,"createTexture")):nullptr;
            if(load) { ++vi57Loads; tex=load(utf8); }
        }
    }
    vi57Textures.push_back({key,tex});
    return tex;
}
static void vi57Image(int tex,float x,float y,float w,float h) {
    HMODULE hook=GetModuleHandleW(L"ViceHook.dll");
    using Draw=void(*)(int,float,float,float,float,float);
    static Draw draw=hook?reinterpret_cast<Draw>(GetProcAddress(hook,"drawImage")):nullptr;
    if(draw && tex>=0) draw(tex,x,y,w,h,1.f);
}
// Reversible hide of catalogued native props ONLY. Never delete or hide an unknown map entity.
struct VI57Hidden { Entity e; uint64_t key; Vector3 pos; bool collisionOff; };
static std::vector<VI57Hidden> vi57Hidden;
static bool vi57HideSupported() {
    for (uint64_t id : {0x5C8A0210F5D85AB9ull,0xF0BA562555D0522Cull,0x805BFB3500369134ull,0x37B27ED0E86B4B03ull,0xF6BAC47309907DF6ull})
        if(!nativeExists(id)) return false;
    return true;
}
static bool vi57Same(const VI57Hidden& h) {
    if(!game::exists(h.e) || game::modelOf(h.e)!=h.key) return false;
    Vector3 p=game::coords(h.e);
    const float x=p.x-h.pos.x,y=p.y-h.pos.y,z=p.z-h.pos.z;
    return x*x+y*y+z*z<0.25f;
}
static bool vi57RestoreOne() {
    while(!vi57Hidden.empty()) {
        VI57Hidden h=vi57Hidden.back(); vi57Hidden.pop_back();
        if(!vi57Same(h)) continue;
        ENTITY::SET_ENTITY_COLLISION(h.e,h.collisionOff?FALSE:TRUE,TRUE,FALSE);
        ENTITY::SET_ENTITY_VISIBLE(h.e,TRUE,FALSE);
        return true;
    }
    return false;
}
static void vi57RestoreAll() { while(vi57RestoreOne()) {} }
static bool vi57Hide(Entity e) {
    if(!vi57HideSupported() || !game::exists(e) || e==game::me() || !ENTITY::IS_ENTITY_AN_OBJECT(e)) return false;
    const uint64_t key=game::modelOf(e);
    if(!vi57Find(key) || !ENTITY::IS_ENTITY_VISIBLE(e) || vi57Hidden.size()>=24) return false;
    for(const auto& h:vi57Hidden) if(h.e==e) return false;
    vi57Hidden.push_back({e,key,game::coords(e),ENTITY::GET_ENTITY_COLLISION_DISABLED(e)!=FALSE});
    ENTITY::SET_ENTITY_COLLISION(e,FALSE,FALSE,FALSE);
    ENTITY::SET_ENTITY_VISIBLE(e,FALSE,FALSE);
    return true;
}
