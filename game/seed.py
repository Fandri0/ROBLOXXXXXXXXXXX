from pathlib import Path
from xml.sax.saxutils import escape
root=Path(__file__).parent
def obj(cls,name,body="",props=""):
    return f'<Item class="{cls}"><Properties><string name="Name">{name}</string>{props}</Properties>{body}</Item>'
def modules(folder):
    return "".join(obj("ModuleScript",f.stem,props='<ProtectedString name="Source">'+escape(f.read_text(encoding="utf-8-sig"))+'</ProtectedString>') for f in (root/folder).glob("*.luau"))
place='<roblox version="4"><External>null</External><External>nil</External>'
place+=obj("Workspace","Workspace",props='<bool name="StreamingEnabled">false</bool>')
place+=obj("Lighting","Lighting",obj("Sky","Sky")+obj("Atmosphere","Atmosphere"))
place+=obj("ServerStorage","ServerStorage",modules("ServerStorage"))
place+=obj("ReplicatedStorage","ReplicatedStorage",obj("Folder","Net",obj("RemoteEvent","Request")+obj("RemoteEvent","Reply")))
place+=obj("StarterGui","StarterGui",obj("ScreenGui","HUD",props='<bool name="ResetOnSpawn">false</bool>'))
with (root/'Throw-a-GPU.rbxlx').open('x',encoding="utf8") as file:
    file.write(place+'</roblox>')
