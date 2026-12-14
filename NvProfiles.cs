// Uses NVIDIA public NVAPI DRS API. No global setting writes, no driver file editing.
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Collections.Generic;
namespace VI53 {
public sealed class Snapshot { public string Profile; public int[] State; public uint[] Value; }
public sealed class Driver : IDisposable {
 [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
 [DllImport("nvapi64.dll", EntryPoint="nvapi_QueryInterface", CallingConvention=CallingConvention.Cdecl)] static extern IntPtr Query(uint id);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int Init();
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int Create(out IntPtr h);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int One(IntPtr h);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl,CharSet=CharSet.Unicode)] delegate int Find(IntPtr h,[MarshalAs(UnmanagedType.LPWStr)] string app,out IntPtr profile,IntPtr data);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int ProfileInfo(IntPtr h,IntPtr p,IntPtr data);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int Get(IntPtr h,IntPtr p,uint id,IntPtr data);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int Change(IntPtr h,IntPtr p,uint id);
 [UnmanagedFunctionPointer(CallingConvention.Cdecl)] delegate int Set(IntPtr h,IntPtr p,IntPtr data);
 static T Fn<T>(uint id) where T:class {IntPtr p=Query(id);if(p==IntPtr.Zero)throw new InvalidOperationException("NVAPI missing interface: "+id.ToString("X"));return (T)(object)Marshal.GetDelegateForFunctionPointer(p,typeof(T));}
 static void Ok(int status,string op){if(status!=0)throw new InvalidOperationException(op+" : NVAPI "+status);}
 static IntPtr Buffer(int size,int ver){IntPtr p=Marshal.AllocHGlobal(size);Marshal.Copy(new byte[size],0,p,size);Marshal.WriteInt32(p,size|(ver<<16));return p;}
 static uint Read(IntPtr p,int o){return unchecked((uint)Marshal.ReadInt32(p,o));}
 static void Write(IntPtr p,int o,uint v){Marshal.WriteInt32(p,o,unchecked((int)v));}
 static string Text(IntPtr p,int offset){return Marshal.PtrToStringUni(IntPtr.Add(p,offset),2048).Split('\0')[0];}
 public static readonly uint[] Ids={0x1057EB71,0x1074C972,0x00A879CF,0x10835002};
 public static readonly string[] Names={"Power management","FXAA","VSync","Max FPS"};
 const int SettingSize=12320, ValueOffset=8220;
 IntPtr session,profile; string profileName;
 public Driver(string exe){if(!Environment.Is64BitProcess)throw new InvalidOperationException("PowerShell x64 requis.");if(!File.Exists(exe)||Path.GetExtension(exe).ToLowerInvariant()!=".exe")throw new InvalidOperationException("Executable moteur absent.");Ok(Fn<Init>(0x0150e828)(),"Initialize");try{Ok(Fn<Create>(0x0694d52e)(out session),"Create session");Ok(Fn<One>(0x375dbd6b)(session),"Load settings");IntPtr a=Buffer(12296,1);try{int s=Fn<Find>(0xeee566b2)(session,Path.GetFullPath(exe),out profile,a);if(s==-166)throw new InvalidOperationException("Profil absent. Ajoute cet executable dans le panneau NVIDIA > Parametres 3D > Parametres de programme, puis reessaie.");Ok(s,"Find application");string name=Text(a,8);if(!String.Equals(Path.GetFileName(name),Path.GetFileName(exe),StringComparison.OrdinalIgnoreCase))throw new InvalidOperationException("Association NVIDIA inattendue.");}finally{Marshal.FreeHGlobal(a);}IntPtr b=Buffer(4116,1);try{Ok(Fn<ProfileInfo>(0x61cd6fd6)(session,profile,b),"Get profile");profileName=Text(b,4);if(Read(b,4108)!=1||String.IsNullOrEmpty(profileName))throw new InvalidOperationException("Profil partage ou global : aucune modification. Creer un profil specifique au moteur.");}finally{Marshal.FreeHGlobal(b);}}catch{Dispose();throw;}}
 public void Dispose(){if(session!=IntPtr.Zero){Fn<One>(0xdad9cff8)(session);session=IntPtr.Zero;}}
 public Snapshot ReadAll(){Snapshot s=new Snapshot{Profile=profileName,State=new int[Ids.Length],Value=new uint[Ids.Length]};for(int i=0;i<Ids.Length;i++){IntPtr b=Buffer(SettingSize,1);try{int code=Fn<Get>(0x73bf8338)(session,profile,Ids[i],b);if(code==-160){s.State[i]=0;continue;}Ok(code,"Get "+Names[i]);if(Read(b,4100)!=Ids[i]||Read(b,4104)!=0)throw new InvalidOperationException("Setting ABI/type mismatch");s.Value[i]=Read(b,ValueOffset);s.State[i]=Read(b,4108)!=0?1:Read(b,4112)!=0?2:3;}finally{Marshal.FreeHGlobal(b);}}return s;}
 void Put(int i,uint val){IntPtr b=Buffer(SettingSize,1);try{Write(b,4100,Ids[i]);Write(b,4104,0);Write(b,ValueOffset,val);Ok(Fn<Set>(0x577dd202)(session,profile,b),"Set "+Names[i]);}finally{Marshal.FreeHGlobal(b);}}
 void Save(){Ok(Fn<One>(0xfcbc7e14)(session),"Save settings");}
 static bool Same(Snapshot s, string p,int[] st,uint[] v){if(s.Profile!=p||st.Length!=Ids.Length||v.Length!=Ids.Length)return false;for(int i=0;i<Ids.Length;i++)if(s.State[i]!=st[i]||s.Value[i]!=v[i])return false;return true;}
 static void Validate(bool[] mask,uint[] v){if(mask.Length!=Ids.Length||v.Length!=Ids.Length||!mask[0]||!mask[1]||!mask[2]||v[0]!=1||v[1]!=0||v[2]!=0x60925292||(mask[3]&&v[3]!=60&&v[3]!=90))throw new InvalidOperationException("Preset invalid.");}
 public void Apply(string name,int[] state,uint[] before,bool[] mask,uint[] target){Validate(mask,target);if(!Same(ReadAll(),name,state,before))throw new InvalidOperationException("Le profil a change depuis la sauvegarde. Aucun changement.");for(int i=0;i<Ids.Length;i++)if(mask[i])Put(i,target[i]);Save();}
 public void Restore(string name,int[] state,uint[] before,bool[] mask,uint[] target){Validate(mask,target);Snapshot cur=ReadAll();if(cur.Profile!=name||state.Length!=Ids.Length||before.Length!=Ids.Length)throw new InvalidOperationException("Profil different.");for(int i=0;i<Ids.Length;i++){if(state[i]<0||state[i]>3)throw new InvalidOperationException("Backup invalid");if(mask[i]&&!(cur.State[i]==state[i]&&cur.Value[i]==before[i])&&!(cur.State[i]==3&&cur.Value[i]==target[i]))throw new InvalidOperationException("Reglage modifie depuis VI Studio : "+Names[i]+". Aucun changement.");}for(int i=0;i<Ids.Length;i++){if(!mask[i]||(cur.State[i]==state[i]&&cur.Value[i]==before[i]))continue;if(state[i]==3)Put(i,before[i]);else if(state[i]==2)Ok(Fn<Change>(0x53f0381e)(session,profile,Ids[i]),"Restore default "+Names[i]);else Ok(Fn<Change>(0xe4a26362)(session,profile,Ids[i]),"Delete override "+Names[i]);}Save();}
}
}
