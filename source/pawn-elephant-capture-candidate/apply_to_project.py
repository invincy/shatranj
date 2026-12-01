#!/usr/bin/env python3
"""Apply source-level presentation patch to the editable Godot project.

This is deliberately not a substitute for a current source tree or an export:
it requires project.godot and all exact integration anchors before writing.
"""
import argparse
from pathlib import Path
import shutil

def replace_once(src, old, new, label):
    if src.count(old)!=1:
        raise ValueError(f"Incompatible main.gd anchor ({label}); no changes written. Rebase manually.")
    return src.replace(old,new,1)

def patch(src):
    r=replace_once
    src=r(src,'const HaathiMotion = preload("res://scripts/haathi_motion.gd")',
          'const HaathiMotion = preload("res://scripts/haathi_motion.gd")\nconst CourtRigRepair = preload("res://scripts/court_rig_repair.gd")\nconst PawnPoseBridge = preload("res://scripts/pawn_pose_bridge.gd")\nconst CaptureCamera = preload("res://scripts/capture_camera.gd")','preloads')
    src=r(src,'\troot.set_meta("piece",p)',
          '\tif role in ["pyada","haathi"]:CourtRigRepair.apply(root,role)\n\troot.set_meta("piece",p)','piece creation')
    src=r(src,'\t\tvar state=PyadaMotion.travel_state(node,target,duration)\n\t\ttween.tween_method(_travel_frame.bind(node,state,PyadaMotion.travel_frame),0.0,state.duration,state.duration)',
          '\t\tvar initial_pose=PawnPoseBridge.snapshot(node)\n\t\tvar state=PyadaMotion.travel_state(node,target,duration)\n\t\tstate["pawn_initial_pose"]=initial_pose\n\t\tPawnPoseBridge.blend(node,initial_pose,0.0)\n\t\ttween.tween_method(_travel_frame.bind(node,state,PyadaMotion.travel_frame),0.0,state.duration,state.duration)','pawn travel')
    src=r(src,'\tframe.call(elapsed,node,state)',
          '\tframe.call(elapsed,node,state)\n\tif state.has("pawn_initial_pose"):PawnPoseBridge.blend(node,state.pawn_initial_pose,elapsed)','pose blending')
    src=r(src,'\tif str(record.piece).to_lower()!="q" or not capture: _animate(attacker,"walk",2.0)',
          '\tif str(record.piece).to_lower()!="p" and (str(record.piece).to_lower()!="q" or not capture): _animate(attacker,"walk",2.0)','avoid walk pre-snap')
    src=r(src,'\tvar capture=record.captured!=""; var mate=record.result=="checkmate"',
          '\tvar capture=record.captured!=""; var mate=record.result=="checkmate"\n\tvar capture_cinematic=cinematic and capture and not is_instance_valid(training)','gameplay cinema snapshot')
    src=r(src,'\t\tif cinematic and not _tutorial_demo():\n\t\t\tactive_tween.tween_method(_camera_blend.bind(camera.position,close,camera.quaternion,_look_quat(close,focus)),0.0,1.0,.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)',
          '\t\tif capture_cinematic:\n\t\t\tvar shot=CaptureCamera.shot(camera,strike_staging,destination,str(record.piece).to_lower(),str(record.captured).to_lower(),viewport.size)\n\t\t\tactive_tween.tween_method(_camera_blend.bind(camera.position,shot.position,camera.quaternion,shot.quaternion),0.0,1.0,.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)','capture framing')
    src=r(src,'\tif cinematic and capture and not _tutorial_demo():','\tif capture_cinematic:','camera restore')
    src=r(src,'func _weapon_contact(node: Node3D,role: String) -> Vector3:\n\tvar rig=HaathiMotion.bind_rig(node)',
          'func _weapon_contact(node: Node3D,role: String) -> Vector3:\n\tif role=="p":\n\t\tvar tip= CourtRigRepair.spear_tip(node)\n\t\tif tip is Vector3:return tip\n\tvar rig=HaathiMotion.bind_rig(node)','actual spear tip')
    src=r(src,'\tacademy.load_progress()',
          '\tvar cinema_config:=ConfigFile.new()\n\tif cinema_config.load("user://cinematic.cfg")==OK:cinematic=bool(cinema_config.get_value("capture","enabled",true))\n\tacademy.load_progress()','load setting')
    src=r(src,'var cinema:=CheckButton.new(); cinema.text="Cinematic captures"; cinema.button_pressed=true',
          'var cinema:=CheckButton.new(); cinema.text="Cinematic captures"; cinema.button_pressed=cinematic','toggle state')
    src=r(src,'cinema.toggled.connect(func(on): cinematic=on); view_box.add_child(cinema)',
          'cinema.toggled.connect(_save_capture_cinematic); view_box.add_child(cinema)','toggle callback')
    src+='\nfunc _save_capture_cinematic(on:bool)->void:\n\tcinematic=on\n\tvar cfg:=ConfigFile.new()\n\tcfg.set_value("capture","enabled",on)\n\tcfg.save("user://cinematic.cfg")\n'
    return src

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('project',type=Path)
    parser.add_argument('--check',action='store_true')
    args=parser.parse_args()
    if not (args.project/'project.godot').is_file():
        raise SystemExit("Full editable Godot project required (project.godot missing).")
    target=args.project/'scripts/main.gd'
    src=target.read_text()
    result=patch(src)
    print("All integration anchors matched.")
    if args.check:return
    here=Path(__file__).parent
    for name in ('court_rig_repair.gd','pawn_pose_bridge.gd','capture_camera.gd'):
        dest=target.parent/name
        if dest.exists() and dest.read_bytes()!=(here/name).read_bytes():
            raise SystemExit(f"Existing differing module: {dest}; no changes written.")
    for name in ('court_rig_repair.gd','pawn_pose_bridge.gd','capture_camera.gd'):
        shutil.copy2(here/name,target.parent/name)
    target.write_text(result)
    print("Presentation patch applied; run Godot editor/import and the regression tests before export.")
if __name__=='__main__':main()
