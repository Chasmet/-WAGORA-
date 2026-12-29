extends Node3D
const Chapters=preload("res://game/Chapters.gd")
const FaunaLife=preload("res://game/FaunaLife.gd")
const Route=preload("res://game/Route.gd")
const Biome=preload("res://game/Biome.gd")
var loop=preload("res://game/Loop.gd").new()
var biome
var sector=0
var rail_nodes=[]
var mile_index:PackedInt32Array=[]
var next_cull=-100.0
var next_boss_move=""
var boss_stage=0
var nim_cast=0.0
var steering=0.0
var brake_fx=false
var shocks=0.0
var boss_time=0.0
var run_d=0.0
var world_events:Array[Dictionary]=[]
var arch:Node3D
var warp_ring:Node3D
var fork:Node3D
var fork_signs=[]
var intent=0
var fauna
const HERO="res://assets/glb/characters/WAGORA-Kovi-animated.glb"
const WAGON="res://assets/glb/wagons/WAGORA-Sillage-animated.glb"
const NIM="res://assets/glb/creatures/WAGORA-Nim-animated.glb"
const PIECE="res://assets/glb/collectibles/WAGORA-Objet-01-Piece-des-Voies-animated.glb"
const GIFT="res://assets/glb/collectibles/WAGORA-Objet-02-Cadeau-du-Sillage-animated.glb"
const ARC=PI/4.0
const RADIUS=9.5
var chapter=0
var segments:Array[Dictionary]=[]
var total=0.0
var rng=RandomNumberGenerator.new()
var wagon:Node3D
var hero:Node3D
var nim:Node3D
var nim_light:OmniLight3D
var camera:Camera3D
var env:WorldEnvironment
var sun:DirectionalLight3D
var scenery:Node3D
var boss:Node3D
var enemies:Array[Dictionary]=[]
var items:Array[Dictionary]=[]
var gates:Array[Dictionary]=[]
var time=0.0
var wagon_model:Node3D
var kovi_model:Node3D
var nim_model:Node3D
var stage_names:Array[String]=[]
var camera_first=true
var graphic_profile=0
var land_material:StandardMaterial3D
var flash:OmniLight3D
var burst_timer=0.0
var branch_mesh:Node3D
var branch_offset=0.0
var branch_start=0.0
var foot_model:Node3D
var water_mesh:MeshInstance3D
var end_view=false

func material(color:Color, roughness:float=0.9, metal:float=0.0, emission:float=0.0)->StandardMaterial3D:
 var m=StandardMaterial3D.new()
 m.albedo_color=color;m.roughness=roughness;m.metallic=metal
 if emission>0:
  m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=emission
 return m

func spawn_asset(path:String,parent:Node3D,where:Vector3=Vector3.ZERO,angle:float=0.0,scale_value:Vector3=Vector3.ONE,animation:String="")->Node3D:
 if not ResourceLoader.exists(path):
  push_error("Asset absent: "+path);return null
 var scene=load(path)
 if not scene is PackedScene:
  push_error("Asset non importé: "+path);return null
 var obj=scene.instantiate() as Node3D
 parent.add_child(obj)
 obj.position=where;obj.rotation.y=angle;obj.scale=scale_value
 if animation!="": play_animation(obj,animation)
 return obj

func play_animation(root:Node,desired:String,loop:bool=true)->void:
 if not is_instance_valid(root):return
 var p=root.find_child("AnimationPlayer",true,false) as AnimationPlayer
 if not p:return
 if not p.has_animation(desired):
  var names=p.get_animation_list()
  if names.is_empty():return
  desired=names[0]
 if p.current_animation==desired and p.is_playing():return
 if loop:p.get_animation(desired).loop_mode=Animation.LOOP_LINEAR
 p.play(desired,0.22)

func create(ch:int,quality:int=0,zone:int=0)->void:
 chapter=ch;sector=zone;graphic_profile=quality;rng.seed=12371+ch*173+sector*501
 scenery=Node3D.new();scenery.name="Secteurs";add_child(scenery)
 setup_light();build_rails()
 biome=Biome.new();add_child(biome);biome.populate(self,chapter,sector,graphic_profile)
 spawn_entities()
 fauna=FaunaLife.new();fauna.name="FauneVivante";add_child(fauna);fauna.populate(self,chapter,total,graphic_profile)
 camera=Camera3D.new();camera.fov=61;camera.near=0.09;camera.far=460
 add_child(camera);camera.current=true
 update_scene(3.0,0.0,0.0,false,0.0,0.0,3.0,0.0,true)

func setup_light()->void:
 env=WorldEnvironment.new();var e=Environment.new();var sky=Sky.new()
 var sm=ProceduralSkyMaterial.new();sm.sky_top_color=Chapters.SKIES[chapter].darkened(0.42)
 sm.sky_horizon_color=Chapters.SKIES[chapter].lightened(0.18)
 sm.ground_bottom_color=Chapters.GROUND[chapter].darkened(0.5);sm.ground_horizon_color=Chapters.SKIES[chapter]
 sm.sun_angle_max=8.0;sm.sun_curve=0.15;sky.sky_material=sm
 e.background_mode=Environment.BG_SKY;e.sky=sky;e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY
 e.ambient_light_color=Chapters.SKIES[chapter];e.ambient_light_energy=0.46
 e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 e.glow_enabled=graphic_profile<2;e.glow_intensity=0.65;e.glow_bloom=0.08
 e.fog_enabled=true;e.fog_light_color=Chapters.SKIES[chapter];e.fog_density=0.0038 if chapter!=8 else 0.010
 e.fog_sky_affect=0.10
 env.environment=e;add_child(env)
 sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-37,-34,0);sun.light_color=Chapters.LIGHT[chapter]
 sun.light_energy=1.35;sun.shadow_enabled=graphic_profile<3;sun.directional_shadow_max_distance=75 if graphic_profile==0 else 40
 add_child(sun)
 flash=OmniLight3D.new();flash.light_color=Color("#ffb05e");flash.omni_range=7;flash.light_energy=0;add_child(flash)

func loop_clearance(d:float)->bool:
 return loop.index>=0 and absf(loop.mid-d)<20.0

func build_rails()->void:
 segments=Route.layout(chapter,sector)
 total=float(segments[-1].start)+float(segments[-1].length)
 loop.prepare(segments,total,chapter,sector)
 mile_index.resize(ceili(total)+2)
 for i in segments.size():
  var seg=segments[i]
  var origin:Vector3=seg.p
  var angle:float=seg.angle
  var slope:float=seg.slope
  for k in range(ceili(seg.start),ceili(seg.start+seg.length)):mile_index[k]=i
  if loop.index>=0 and absi(i-loop.index)<=1:
   rail_nodes.append(null)
   continue
  var kind="Rail-Courbe" if seg.curve!=0 else "Rail-Rampe" if slope!=0 else "Rail-Droit"
  var rail=spawn_asset(Chapters.world_path(chapter,kind),scenery,origin,angle)
  if rail:
   if seg.curve==-1:rail.scale.x=-1
   if slope<0:
    rail.rotation.y=angle+PI
    rail.position=origin+Vector3(0,slope,8).rotated(Vector3.UP,angle)
   rail_nodes.append(rail)
 loop.build(self)
 branch_start=total*0.43
 # Native rail mesh creates a bypass at the junction. The route reconnects smoothly.
 branch_mesh=Node3D.new();scenery.add_child(branch_mesh)
 var rail_mat=material(Color("#bead86"),0.32,0.65)
 var timber=material(Color("#6c4d34"))
 for i in range(24):
  var d=branch_start+float(i)*1.0
  var a=position_at(d)+right_at(d)*bypass(d,1)
  var b=position_at(d+1.0)+right_at(d+1.0)*bypass(d+1.0,1)
  var heading=(b-a).normalized()
  for side in [-0.62,0.62]:
   var off=Vector3(heading.z,0,-heading.x)*side
   beam(branch_mesh,a+off+Vector3.UP*0.08,b+off+Vector3.UP*0.08,0.08,rail_mat)
  var tie=box_mesh(Vector3(1.9,0.12,0.26),timber)
  branch_mesh.add_child(tie);tie.position=a-Vector3.UP*0.12;tie.rotation.y=atan2(heading.x,heading.z)
 # A second bypass on the left gives a real two-choice route.
 for i in range(24):
  var d=branch_start+float(i)
  var a=position_at(d)+right_at(d)*bypass(d,-1)
  var b=position_at(d+1.0)+right_at(d+1.0)*bypass(d+1.0,-1)
  var heading=(b-a).normalized()
  for side in [-0.62,0.62]:
   var off=Vector3(heading.z,0,-heading.x)*side
   beam(branch_mesh,a+off+Vector3.UP*0.08,b+off+Vector3.UP*0.08,0.08,rail_mat)
  var tie=box_mesh(Vector3(1.9,0.12,0.26),timber)
  branch_mesh.add_child(tie);tie.position=a-Vector3.UP*0.12;tie.rotation.y=atan2(heading.x,heading.z)

func segment_point(s:Dictionary,t:float)->Vector3:
 var c=float(s.curve);var local=Vector3(0,float(s.slope)*t,8*t)
 if c!=0.0:local=Vector3(c*RADIUS*(1.0-cos(ARC*t)),0,RADIUS*sin(ARC*t))
 var o:Vector3=s.p
 return o+local.rotated(Vector3.UP,float(s.angle))
func segment_at(d:float)->Dictionary:
 var n=clampf(d,0,total-0.002)
 var i=mile_index[int(n)]
 if i+1<segments.size() and n>=float(segments[i+1].start):i+=1
 return segments[i]
func position_at(d:float)->Vector3:
 var s=segment_at(d);return segment_point(s,clampf((d-float(s.start))/float(s.length),0.0,1.0))
func heading_at(d:float)->float:
 var s=segment_at(d);return float(s.angle)+float(s.curve)*ARC*clampf((d-float(s.start))/float(s.length),0,1)
func right_at(d:float)->Vector3:return Vector3.RIGHT.rotated(Vector3.UP,heading_at(d))
func bypass(d:float,side:int)->float:
 if d<branch_start or d>branch_start+24:return 0.0
 return sin((d-branch_start)/24.0*PI)*3.2*float(side)
func ground_y(d:float,x:float)->float:
 if is_instance_valid(biome):return biome.terrain_height(self,d,x)
 return position_at(d).y-0.43
func box_mesh(size:Vector3,mat:Material)->MeshInstance3D:
 var m=BoxMesh.new();m.size=size
 var o=MeshInstance3D.new();o.mesh=m;o.material_override=mat;return o
func beam(parent:Node3D,a:Vector3,b:Vector3,width:float,mat:Material)->void:
 var obj=box_mesh(Vector3(width,width,a.distance_to(b)),mat);parent.add_child(obj);obj.position=(a+b)*0.5;obj.look_at(b,Vector3.UP)
func multimesh(mesh:Mesh,mat:Material,transforms:Array[Transform3D],shadow:bool=true)->void:
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=transforms.size()
 for i in range(transforms.size()):mm.set_instance_transform(i,transforms[i])
 var node=MultiMeshInstance3D.new();node.multimesh=mm;node.material_override=mat
 if not shadow:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 scenery.add_child(node)
func mesh_bounds(root:Node3D)->AABB:
 var result=AABB();var first=true
 var meshes=root.find_children("*","MeshInstance3D",true,false)
 if root is MeshInstance3D:meshes.append(root)
 for child in meshes:
  var mi=child as MeshInstance3D
  if not mi.mesh:continue
  var local_xform=root.global_transform.affine_inverse()*mi.global_transform
  var transformed=local_xform*mi.get_aabb()
  result=transformed if first else result.merge(transformed);first=false
 return result
func spawn_entities()->void:
 wagon=Node3D.new();wagon.name="Sillage";add_child(wagon)
 wagon_model=spawn_asset(WAGON,wagon,Vector3.ZERO,0,Vector3.ONE*2.0,"Sillage_Idle")
 hero=Node3D.new();hero.name="Kovi";wagon.add_child(hero);hero.position=Vector3(0,0.43,-0.14)
 kovi_model=spawn_asset(HERO,hero,Vector3.ZERO,0,Vector3.ONE*1.40,"Kovi_Drive_Wagon")
 foot_model=Node3D.new();foot_model.name="Kovi_A_Pied";add_child(foot_model)
 spawn_asset(HERO,foot_model,Vector3.ZERO,0,Vector3.ONE*1.5,"Kovi_Idle_Breathe");foot_model.visible=false
 nim=Node3D.new();nim.name="Nim";add_child(nim)
 nim_model=spawn_asset(NIM,nim,Vector3.ZERO,0,Vector3.ONE*2.6,"Nim_Idle_Hover")
 var gl=SphereMesh.new();gl.radius=0.31;gl.height=0.62
 var halo=MeshInstance3D.new();halo.mesh=gl
 var hm=material(Color(0.63,0.38,1.0,0.095),0.2,0,1.6);hm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;hm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 halo.material_override=hm;nim.add_child(halo);halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 nim_light=OmniLight3D.new();nim_light.light_color=Color("#bea2ff");nim_light.omni_range=3.0;nim_light.light_energy=1.8;nim.add_child(nim_light)
 # Bunches of coins describe the curve rather than filling the vanishing point.
 var gifts=[GIFT,PIECE]
 var sizes=[0.0,0.0]
 var centers=[Vector3.ZERO,Vector3.ZERO]
 for i in range(48):
  var at=18.0+(total-82.0)*float(i/3)/16.0+2.6*(i%3)
  if loop.contains(at):continue
  if at>branch_start-4 and at<branch_start+28:continue
  var side=0.0
  var k=0 if (i%15==8) else 1
  var holder=Node3D.new();holder.name="Objet_%02d"%i;scenery.add_child(holder);holder.position=position_at(at)+Vector3.UP*0.61
  var item=spawn_asset(gifts[k],holder,Vector3.ZERO,heading_at(at),Vector3.ONE,"Idle")
  if item:
   if sizes[k]==0.0:
    var bounds=mesh_bounds(item)
    sizes[k]=(0.54 if k==0 else 0.39)/maxf(0.01,bounds.size[bounds.size.max_axis_index()])
    centers[k]=bounds.get_center()
   item.position=-(centers[k] as Vector3).rotated(Vector3.UP,heading_at(at))*float(sizes[k]);item.scale=Vector3.ONE*float(sizes[k])
   items.append({"d":at,"side":side,"node":holder,"value":6 if k==0 else 1,"done":false})
 world_events=Route.events(chapter,sector,total)
 for e in world_events:
  var mark=Node3D.new();scenery.add_child(mark);mark.position=position_at(e.d);mark.rotation.y=heading_at(e.d);e.node=mark
  match e.kind:
   "attack":
    var foe=spawn_asset(Chapters.enemy_path(chapter),mark,Vector3.UP*0.18,PI,Vector3.ONE,"Alert")
    if foe:
     var bb=mesh_bounds(foe);foe.scale=Vector3.ONE*clampf(1.48/maxf(0.1,bb.size.x),0.38,1.8)
     e.actor=foe
    beacon(mark,"!",Color("#ff6460"),2.32)
   "jump":
    var b=material(Color("#493431"),0.54,0.14)
    for k in [-1,0,1]:
     var c=box_mesh(Vector3(0.68,0.41,0.45),b);mark.add_child(c);c.position=Vector3(k*0.68,0.37,0)
     for a in [-1,1]:
      var tape=box_mesh(Vector3(0.085,0.39,0.47),material(Color("#ffbc53"),0.45,0.1,0.85));mark.add_child(tape);tape.position=c.position+Vector3(a*0.13,0,0);tape.rotation.z=-0.42
    beacon(mark,"▲",Color("#60ffd1"),1.42)
   "brake":
    signal_posts(mark,Color("#ff864b"));beacon(mark,"15",Color("#ff9757"),2.48)
   "gate":
    signal_posts(mark,Color("#ffd477"));beacon(mark,"◆",Color("#ffda69"),2.37)
    var rod=box_mesh(Vector3(2.64,0.18,0.2),material(Color("#e49f50"),0.4,0.4,0.25));mark.add_child(rod);rod.position.y=0.68
    if e.type=="rescue":
     var bag=spawn_asset(GIFT,mark,Vector3(e.side*2.7,0.35,0),0,Vector3.ONE,"Idle")
     if bag:bag.scale=Vector3.ONE*0.7
 fork=Node3D.new();scenery.add_child(fork);fork.position=position_at(branch_start+2);fork.rotation.y=heading_at(branch_start+2)
 for sign_dir in [1,-1]:
  var stem=Node3D.new();fork.add_child(stem);stem.position=Vector3(sign_dir*2.2,0,0)
  beacon(stem,"+" if sign_dir==1 else "◆",Color("#59f3bf") if sign_dir==1 else Color("#ffca4f"),2.5)
  fork_signs.append(stem)
 arch=Node3D.new();scenery.add_child(arch)
 arch.position=position_at(total-16);arch.rotation.y=heading_at(total-16)
 if sector<7:
  signal_posts(arch,Color("#54fad9"))
  warp_ring=ring(arch,1.99,0.045,Color("#5fffd7"));warp_ring.position.y=1.62
  beacon(arch,"◆",Color("#64ffcf"),3.65)
 else:
  var bd=total-9.0
  boss=spawn_asset(Chapters.boss_path(chapter),scenery,position_at(bd)+Vector3.UP*0.13,heading_at(bd)+PI,Vector3.ONE,"B%02d_Idle"%(chapter+1))
  if boss:
   var bb=mesh_bounds(boss);boss.scale=Vector3.ONE*clampf(4.5/maxf(0.01,bb.size.y),0.34,1.5)
  warp_ring=ring(arch,1.84,0.062,Color("#ff7041"));warp_ring.position.y=1.55;warp_ring.hide()

func ring(parent:Node3D,radius:float,width:float,col:Color)->MeshInstance3D:
 var tor=TorusMesh.new();tor.inner_radius=radius-width;tor.outer_radius=radius+width;tor.rings=32;tor.ring_segments=7
 var o=MeshInstance3D.new();o.mesh=tor;o.rotation.x=PI/2;parent.add_child(o)
 o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;o.material_override=material(col,0.42,0.2,1.35)
 return o
func signal_posts(anchor:Node3D,color:Color)->void:
 var iron=material(Color("#204456"),0.45,0.56)
 var brass=material(Color("#cd9147"),0.32,0.6)
 for side in [-1,1]:
  for part in [[0.38,0.45,0.2,iron],[0.2,2.1,1.1,iron],[0.32,0.12,1.88,brass],[0.29,0.4,2.14,material(color,0.34,0.2,1.25)],[0.39,0.11,2.39,brass]]:
   var m=box_mesh(Vector3(part[0],part[1],part[0]),part[3]);anchor.add_child(m);m.position=Vector3(1.48*side,part[2],0)
func beacon(anchor:Node3D,icon:String,color:Color,y:float)->void:
 var l=Label3D.new();anchor.add_child(l);l.text=icon;l.position.y=y;l.pixel_size=0.011;l.font_size=64;l.modulate=color;l.outline_size=13;l.outline_modulate=Color("#101a28");l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.shaded=false;l.double_sided=true
func fire_at(target:Vector3)->void:
 nim_cast=0.65
 play_animation(nim_model,"Nim_Defensive_Attack",false)
 var from=nim.position
 if from.distance_to(target)<0.2:return
 var beam_fx=Node3D.new();add_child(beam_fx)
 beam(beam_fx,from,target,0.062,material(Color("#ebbcff"),0.4,0,2.75))
 var tw=create_tween()
 tw.tween_interval(0.16);tw.tween_callback(beam_fx.queue_free)
func impact(kick:float)->void:
 shocks=kick
func cull(d:float)->void:
 if absf(next_cull-d)<3.0:return
 next_cull=d
 for i in rail_nodes.size():
  if not rail_nodes[i]:continue
  var distance=float(segments[i].start)-d;rail_nodes[i].visible=distance>=-28 and distance<=158
 for ev in world_events:
  var distance=float(ev.d)-d
  var on=not ev.done and distance>=-5.0 and distance<86
  ev.node.visible=on
  ev.node.process_mode=Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
 for it in items:
  it.node.process_mode=Node.PROCESS_MODE_INHERIT if absf(float(it.d)-d)<64 and not it.done else Node.PROCESS_MODE_DISABLED
 branch_mesh.visible=absf(d-branch_start)<109
 fork.visible=absf(d-branch_start)<69 and d<branch_start+1
 arch.visible=total-d<124.0
 if is_instance_valid(boss):boss.visible=total-d<130.0
func burst(at:Vector3,enabled:bool)->void:
 if not enabled:return
 flash.position=at+Vector3.UP*0.7;flash.light_energy=3.0;burst_timer=0.3
 var ps=CPUParticles3D.new();add_child(ps);ps.position=at;ps.amount=18;ps.lifetime=0.65;ps.one_shot=true;ps.emitting=true
 ps.direction=Vector3.UP;ps.spread=75;ps.initial_velocity_min=0.8;ps.initial_velocity_max=3.6;ps.gravity=Vector3(0,-5,0)
 var mesh=SphereMesh.new();mesh.radius=0.075;mesh.height=0.15;mesh.radial_segments=5;mesh.rings=3;mesh.material=material(Color("#ffbe6e"),0.5,0,1.5);ps.mesh=mesh
 get_tree().create_timer(1.0).timeout.connect(ps.queue_free)

func update_scene(d:float,v:float,dt:float,on_foot:bool,offset:float,jump:float,foot_d:float,foot_side:float,reduced:bool=false)->void:
 time+=dt
 if not is_instance_valid(wagon):return
 var base=position_at(d);var heading=heading_at(d)
 wagon.position=base+right_at(d)*offset+Vector3.UP*(0.16+(0.0 if on_foot else jump)+sin(time*8.0)*minf(v*0.002,0.025))
 var ahead=position_at(d+1.25)-position_at(d-1.25)
 if absf(offset)>0.01:
  ahead+=right_at(d)*(bypass(d+1.25,signi(roundi(offset*200)))-bypass(d-1.25,signi(roundi(offset*200))))
 wagon.rotation=Vector3(-atan2(ahead.y,Vector2(ahead.x,ahead.z).length()),atan2(ahead.x,ahead.z),0.0)
 wagon.rotation.z=lerpf(wagon.rotation.z,-sin(time*2.4)*minf(v*0.0015,0.02),minf(dt*4,1))
 var inverted=loop.contains(d)
 if inverted:
  wagon.basis=loop.frame(d)
  wagon.position=loop.point(d)+wagon.basis.y*0.16
 hero.visible=not on_foot;foot_model.visible=on_foot
 if on_foot:
  var fp=position_at(foot_d)+right_at(foot_d)*foot_side;fp.y=maxf(ground_y(foot_d,foot_side),position_at(foot_d).y)+jump
  foot_model.position=fp;foot_model.rotation.y=heading_at(foot_d)
 else:
  play_animation(kovi_model,"Kovi_Drive_Wagon" if v>0.15 else "Kovi_Idle_Breathe")
 play_animation(wagon_model,"Sillage_Brake" if brake_fx and v>0.5 else "Sillage_Roll_Fast" if v>10 else "Sillage_Roll_Cruise" if v>1.0 else "Sillage_Idle")
 var focus=foot_model.position if on_foot else wagon.position
 if is_instance_valid(fauna):fauna.tick(dt,focus,foot_d if on_foot else d,graphic_profile)
 # Independent companion with changing orbit, inspection and occasional resting on wagon.
 var phase=fmod(time,26.0);var target=focus+right_at(d)*(0.96+sin(time*0.47)*0.31)+Vector3.UP*(1.0+sin(time*2.1)*0.14)+Vector3(0,0,0.88+cos(time*0.43)*1.10).rotated(Vector3.UP,heading)
 if phase>21 and not on_foot:target=wagon.position+Vector3(0.14,0.65,-0.28).rotated(Vector3.UP,heading)
 if camera_first:nim.position=target
 else:nim.position=nim.position.lerp(target,1.0-exp(-dt*3.4))
 nim.rotation.y=heading+sin(time*0.6)*0.6
 if inverted:
  nim.position=focus+wagon.basis*Vector3(1.05,1.14+sin(time*2.0)*0.14,0.68)
  nim.basis=wagon.basis
 else:nim.rotation=Vector3(0,heading+sin(time*0.6)*0.6,0)
 nim_light.light_energy=1.3+sin(time*2.6)*0.34
 nim_cast=maxf(0.0,nim_cast-dt)
 if nim_cast==0.0:play_animation(nim_model,"Nim_Rest" if phase>21 else "Nim_Fly_Forward")

 var vd=foot_d if on_foot else d
 cull(vd);biome.tick(dt,vd)
 for en in world_events:
  if en.done or not en.node.visible or not en.has("actor"):continue
  var ed=float(en.d)-vd
  var foe:Node3D=en.actor
  foe.position.x=sin(time*2.1+en.d)*clampf((ed-2)/18.0,0.0,1.0)*1.3
  foe.position.z=sin(time*1.6)*0.25
  play_animation(foe,"Attack" if ed<7 else "Alert" if ed<24 else "Patrol")
 for it in items:
  if it.done:continue
  var rel=float(it.d)-vd
  it.node.visible=rel>-0.56 and rel<59.0
  if it.node.visible:it.node.rotation.y=sin(it.d*3+time)*0.28
 var target_yaw=heading_at(vd+1.4)
 var direct=Vector3(0,0,1).rotated(Vector3.UP,target_yaw)
 var uphill=clampf((position_at(vd+5).y-position_at(vd-3).y)/8.0,-0.2,0.2)
 var stable=focus-Vector3.UP*(jump*0.64)
 var desired=stable-direct*(4.85+v*0.032)+Vector3.UP*(2.36-3.1*uphill)
 if on_foot:desired=stable-direct*3.4+Vector3.UP*1.98
 if camera_first:camera.position=desired;camera_first=false
 else:camera.position=camera.position.lerp(desired,1.0-exp(-dt*9.5))
 var aim=stable+direct*3.15+Vector3.UP*(0.78+uphill*3.1)
 if is_instance_valid(boss) and total-d<38:aim.y+=(1.0-smoothstep(19.0,38.0,total-d))*0.69
 camera.look_at(aim,Vector3.UP)
 if inverted:
  # Le repère local reste continu aux deux tangentes verticales.
  var frame=wagon.basis
  camera.position=focus+frame*Vector3(0,2.52,-5.24)
  camera.look_at(focus+frame*Vector3(0,0.89,2.1),frame.y)
 var target_fov=65.0 if inverted else 59.0+v*0.32
 camera.fov=lerpf(camera.fov,target_fov,minf(1,dt*3))
 shocks=maxf(0.0,shocks-dt*2.4)
 camera.h_offset=0 if reduced else shocks*0.095*sin(time*59.0)
 camera.v_offset=0 if reduced else shocks*0.081*cos(time*68.2)
 if burst_timer>0:
  burst_timer-=dt;flash.light_energy=maxf(0,burst_timer*8)
 else:flash.light_energy=0

func set_graphics(profile:int)->void:
 graphic_profile=profile
 if is_instance_valid(sun):sun.shadow_enabled=profile<3;sun.directional_shadow_max_distance=75 if profile==0 else 38
 if is_instance_valid(env):env.environment.glow_enabled=profile<2

