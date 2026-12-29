extends Node3D
const Chapters=preload("res://game/Chapters.gd")
const FaunaLife=preload("res://game/FaunaLife.gd")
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

func create(ch:int,quality:int=0)->void:
 chapter=ch;graphic_profile=quality;rng.seed=12371+ch*173
 scenery=Node3D.new();scenery.name="Secteurs";add_child(scenery)
 setup_light()
 build_rails()
 build_land()
 build_scenery()
 spawn_entities()
 fauna=FaunaLife.new();fauna.name="FauneVivante";add_child(fauna);fauna.populate(self,chapter,total,graphic_profile)
 camera=Camera3D.new();camera.fov=59;camera.near=0.06;camera.far=240
 add_child(camera);camera.current=true
 update_scene(3.0,0.0,0.0,false,0.0,0.0,1.0,0.0,true)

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

func build_rails()->void:
 var origin=Vector3.ZERO
 var angle=0.0
 # 5 connected sectors, with a different curvature rhythm per biome. No teleportation between rail segments.
 var count=48+chapter*2
 var direction=1
 for i in range(count):
  var kind="Rail-Droit";var sign_curve=0;var slope=0.0
  var k=i%12
  if k==3 or k==7:
   sign_curve=direction if k==3 else -direction;kind="Rail-Courbe"
  elif k==5 or k==10:
   slope=1.25 if k==5 else -1.25;kind="Rail-Rampe"
  if k==11:direction*=-1
  var length=8.0 if sign_curve==0 else RADIUS*ARC
  var s={"start":total,"length":length,"p":origin,"angle":angle,"curve":sign_curve,"slope":slope}
  segments.append(s)
  var mesh=spawn_asset(Chapters.world_path(chapter,kind),scenery,origin,angle)
  if mesh:
   if sign_curve==-1:mesh.scale.x=-1
   if slope<0:
    # Downhill uses the ramp rotated 180° and placed at the lower end.
    mesh.rotation.y=angle+PI
    mesh.position=origin+Vector3(0,slope,8).rotated(Vector3.UP,angle)
  origin=segment_point(s,1.0);angle+=float(sign_curve)*ARC;total+=length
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
 var n=clampf(d,0,total-0.001)
 for s in segments:
  if n<float(s.start)+float(s.length):return s
 return segments[-1]
func position_at(d:float)->Vector3:
 var s=segment_at(d);return segment_point(s,clampf((d-float(s.start))/float(s.length),0.0,1.0))
func heading_at(d:float)->float:
 var s=segment_at(d);return float(s.angle)+float(s.curve)*ARC*clampf((d-float(s.start))/float(s.length),0,1)
func right_at(d:float)->Vector3:return Vector3.RIGHT.rotated(Vector3.UP,heading_at(d))
func bypass(d:float,side:int)->float:
 if d<branch_start or d>branch_start+24:return 0.0
 return sin((d-branch_start)/24.0*PI)*3.2*float(side)
func ground_y(d:float,x:float)->float:
 var a=absf(x);return position_at(d).y-0.43 + smoothstep(2.2,12.0,a)*(sin(d*0.075+x*0.19)*1.2+cos(d*0.041-x*0.26)*0.75)+smoothstep(10,30,a)*(1.6+sin(d*0.027+x*0.12)*2.8)

func build_land()->void:
 var st=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var noise=FastNoiseLite.new();noise.seed=chapter*91+52;noise.frequency=0.105
 var ds=2.0;var width_step=2.0
 for i in range(int(total/ds)):
  var da=float(i)*ds;var db=da+ds
  for j in range(-14,14):
   var xa=float(j)*width_step;var xb=xa+width_step
   for v in [Vector2(da,xa),Vector2(db,xa),Vector2(da,xb),Vector2(da,xb),Vector2(db,xa),Vector2(db,xb)]:
    var pt=position_at(v.x)+right_at(v.x)*v.y;pt.y=ground_y(v.x,v.y)
    var shade=clampf(0.5+noise.get_noise_2d(v.x,v.y),0.0,1.0)
    var col=Chapters.GROUND[chapter].lerp(Chapters.GROUND[chapter].lightened(0.34),shade*0.8)
    if absf(v.y)<2.1:col=Color("#806d54").lerp(Chapters.GROUND[chapter],0.3)
    st.set_color(col);st.add_vertex(pt)
 st.generate_normals();var mesh=st.commit()
 land_material=material(Chapters.GROUND[chapter]);land_material.vertex_color_use_as_albedo=true;land_material.cull_mode=BaseMaterial3D.CULL_DISABLED
 var land=MeshInstance3D.new();land.mesh=mesh;land.material_override=land_material;scenery.add_child(land)
 # Actual terrain collision for future physics actors.
 var body=StaticBody3D.new();var shape=CollisionShape3D.new();shape.shape=mesh.create_trimesh_shape();body.add_child(shape);land.add_child(body)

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
func build_scenery()->void:
 var trunks:Array[Transform3D]=[];var crowns:Array[Transform3D]=[];var bushes:Array[Transform3D]=[];var stones:Array[Transform3D]=[];var flowers:Array[Transform3D]=[];var grass:Array[Transform3D]=[]
 var qty=210 if graphic_profile==0 else 130
 for i in range(qty):
  var d=rng.randf_range(3,total-4);var x=rng.randf_range(3.9,24.0)*(1 if i%2==0 else -1)
  var pos=position_at(d)+right_at(d)*x;pos.y=ground_y(d,x)
  var h=rng.randf_range(2.0,5.0)*(1.8 if chapter==1 else 1.0)
  var yaw=rng.randf_range(0,TAU)
  if chapter in [2,3,4,7,9]:
   var k=rng.randf_range(0.5,2.1)
   stones.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(k,k*1.6,k)),pos+Vector3.UP*k*0.5))
   continue
  trunks.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(0.26,h,0.26)),pos+Vector3.UP*h*0.5))
  for j in range(3):
   var scale_factor=h*(0.39-0.07*j)
   var crown_pos=pos+Vector3.UP*(h*(0.62+0.18*j))+Vector3(rng.randf_range(-0.55,0.55),0,rng.randf_range(-0.55,0.55))
   crowns.append(Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3(scale_factor,scale_factor*0.83,scale_factor)),crown_pos))
 for i in range(qty*4):
  var d=rng.randf_range(0,total);var x=rng.randf_range(2.1,10.5)*(1 if i%2==0 else -1)
  var pos=position_at(d)+right_at(d)*x;pos.y=ground_y(d,x)
  var scale_factor=rng.randf_range(0.14,0.48)
  bushes.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(scale_factor,scale_factor*0.65,scale_factor)),pos+Vector3.UP*scale_factor*0.3))
  flowers.append(Transform3D(Basis().scaled(Vector3.ONE*0.10),pos+Vector3.UP*(scale_factor*0.7)))
  if i%4==0:stones.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(0.2,0.65)),pos+Vector3.UP*0.12))
 for i in range(qty*9):
  var d=rng.randf_range(0,total);var x=rng.randf_range(1.9,9.0)*(1 if i%2==0 else -1)
  var pos=position_at(d)+right_at(d)*x;pos.y=ground_y(d,x)+0.11
  grass.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(rng.randf_range(0.04,0.08),rng.randf_range(0.18,0.46),0.075)),pos))
 var cylinder=CylinderMesh.new();cylinder.top_radius=0.59;cylinder.bottom_radius=1.0;cylinder.height=1.0;cylinder.radial_segments=7
 var sphere=SphereMesh.new();sphere.radius=1.0;sphere.height=2.0;sphere.radial_segments=14;sphere.rings=7
 var prism=PrismMesh.new()
 var rock=SphereMesh.new();rock.radius=1.0;rock.height=1.4;rock.radial_segments=6;rock.rings=3
 multimesh(cylinder,material(Color("#624938")),trunks)
 multimesh(sphere,material(Chapters.FLORA[chapter].darkened(0.08)),crowns)
 multimesh(sphere,material(Chapters.FLORA[chapter].lightened(0.19)),bushes,false)
 multimesh(rock,material(Chapters.GROUND[chapter].darkened(0.1)),stones)
 multimesh(sphere,material(Color("#dd9de8") if chapter!=3 else Color("#ffb86b"),0.8,0,0.1),flowers,false)
 multimesh(prism,material(Chapters.FLORA[chapter].lightened(0.14)),grass,false)
 # Existing authored panorama and stations are real animated 3D assets.
 for i in range(3):
  var d=total*(0.12+float(i)*0.35);var side=1 if i%2==0 else -1
  var obj=spawn_asset(Chapters.world_path(chapter,"Panorama-anime"),scenery,position_at(d)+right_at(d)*side*30+Vector3.DOWN*0.9,heading_at(d),Vector3.ONE,"Ambiance")
  if obj:obj.name="Panorama_%d"%i
 for fraction in [0.025,0.23,0.51,0.76,0.97]:
  var d=total*fraction
  var station=spawn_asset(Chapters.world_path(chapter,"Gare-anime"),scenery,position_at(d)+right_at(d)*4.0,heading_at(d),Vector3.ONE,"Ambiance")
  if station: station.name="Gare_%d"%int(d)
 # Shallow dynamic water or biome-specific flowing material on the valley side.
 var water=PlaneMesh.new();water.size=Vector2(10,65);water.subdivide_width=6;water.subdivide_depth=24
 var sh=Shader.new();sh.code="shader_type spatial; render_mode cull_disabled; uniform vec4 water_color:source_color=vec4(0.1,0.54,0.63,1.0); void vertex(){VERTEX.y+=sin(VERTEX.z*0.7+TIME*1.3)*0.055+cos(VERTEX.x*2.0+TIME)*0.025;} void fragment(){float w=sin(UV.y*42.0+TIME*1.9+sin(UV.x*18.0))*0.5+0.5; ALBEDO=mix(water_color.rgb,water_color.rgb*1.4,w*0.20); METALLIC=0.25; ROUGHNESS=0.22;}"
 var wm=ShaderMaterial.new();wm.shader=sh
 wm.set_shader_parameter("water_color", Color("#ba492a") if chapter==3 else Color("#318899") if chapter not in [2,7,9] else Color("#6761a4"))
 for i in range(4):
  var d=total*(0.16+float(i)*0.23)
  var w=MeshInstance3D.new();w.mesh=water;w.material_override=wm;scenery.add_child(w)
  w.position=position_at(d)+right_at(d)*19.5+Vector3.DOWN*0.28;w.rotation.y=heading_at(d)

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
 var gl=SphereMesh.new();gl.radius=0.27;gl.height=0.54
 var halo=MeshInstance3D.new();halo.mesh=gl
 var hm=material(Color(0.63,0.38,1.0,0.13),0.2,0,1.6);hm.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;hm.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 halo.material_override=hm;nim.add_child(halo);halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 nim_light=OmniLight3D.new();nim_light.light_color=Color("#bea2ff");nim_light.omni_range=3.0;nim_light.light_energy=1.8;nim.add_child(nim_light)
 for i in range(36):
  var d=15.0+(total-45)*float(i)/36.0
  var side=0.0 if i%5!=0 else -2.35
  var holder=Node3D.new();holder.name="Objet_%02d"%i;scenery.add_child(holder);holder.position=position_at(d)+right_at(d)*side+Vector3.UP*0.48
  var item=spawn_asset(GIFT if i%8==0 else PIECE,holder,Vector3.ZERO,0,Vector3.ONE,"Idle")
  if item:
   var bounds=mesh_bounds(item)
   if bounds.size.length()>0.01:
    var factor=(0.50 if i%8==0 else 0.38)/maxf(bounds.size.x,maxf(bounds.size.y,bounds.size.z))
    item.position=-bounds.get_center()*factor;item.scale=Vector3.ONE*factor
   items.append({"d":d,"side":side,"node":holder,"value":6 if i%8==0 else 1,"done":false})
 for i in range(6):
  var d=total*(0.13+float(i)*0.12)
  var e=spawn_asset(Chapters.enemy_path(chapter),scenery,position_at(d)+right_at(d)*2.1,heading_at(d),Vector3.ONE*1.2,"Idle")
  if e:enemies.append({"d":d,"node":e,"done":false})
 for i in range(4):
  var d=total*(0.20+0.19*float(i));var g=Node3D.new();scenery.add_child(g);g.position=position_at(d)
  var pillar_mat=material(Color("#173b45"),0.43,0.3);var em=material(Color("#f7b258"),0.25,0.1,1.6)
  for side in [-1,1]:
   var pole=box_mesh(Vector3(0.22,2.2,0.22),pillar_mat);g.add_child(pole);pole.position=right_at(d)*1.6*side+Vector3.UP*1.1
   var lamp=box_mesh(Vector3(0.35,0.33,0.35),em);g.add_child(lamp);lamp.position=right_at(d)*1.6*side+Vector3.UP*2.2
  gates.append({"d":d,"node":g,"done":false})
 var bd=total-13
 boss=spawn_asset(Chapters.boss_path(chapter),scenery,position_at(bd)+Vector3.UP*0.06,heading_at(bd)+PI,Vector3.ONE,"B%02d_Idle"%(chapter+1))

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
 wagon.position=base+right_at(d)*offset+Vector3.UP*(0.14+jump+sin(time*8.0)*minf(v*0.002,0.025))
 wagon.rotation.y=heading
 wagon.rotation.z=lerpf(wagon.rotation.z,-sin(time*2.4)*minf(v*0.0015,0.02),minf(dt*4,1))
 hero.visible=not on_foot;foot_model.visible=on_foot
 if on_foot:
  var fp=position_at(foot_d)+right_at(foot_d)*foot_side;fp.y=maxf(ground_y(foot_d,foot_side),position_at(foot_d).y)+jump
  foot_model.position=fp;foot_model.rotation.y=heading_at(foot_d)
 else:
  play_animation(kovi_model,"Kovi_Drive_Wagon" if v>0.15 else "Kovi_Idle_Breathe")
 play_animation(wagon_model,"Sillage_Roll_Cruise" if v>1.0 else "Sillage_Idle")
 var focus=foot_model.position if on_foot else wagon.position
 if is_instance_valid(fauna):fauna.tick(dt,focus,foot_d if on_foot else d,graphic_profile)
 # Independent companion with changing orbit, inspection and occasional resting on wagon.
 var phase=fmod(time,26.0);var target=focus+right_at(d)*(0.9+sin(time*0.47)*0.6)+Vector3.UP*(1.0+sin(time*2.1)*0.14)+Vector3(0,0,cos(time*0.43)*1.7).rotated(Vector3.UP,heading)
 if phase>21 and not on_foot:target=wagon.position+Vector3(0.14,0.65,-0.28).rotated(Vector3.UP,heading)
 if camera_first:nim.position=target
 else:nim.position=nim.position.lerp(target,1.0-exp(-dt*3.4))
 nim.rotation.y=heading+sin(time*0.6)*0.6;nim_light.light_energy=1.3+sin(time*2.6)*0.34
 play_animation(nim_model,"Nim_Rest" if phase>21 else "Nim_Fly_Forward")
 for en in enemies:
  if not en.done and is_instance_valid(en.node):
   var ed=float(en.d);var side=2.1+sin(time*0.8+ed)*0.8
   en.node.position=position_at(ed)+right_at(ed)*side+Vector3.UP*0.12
 # Never allow uncollected props between the navigation camera and Sillage to dominate framing.
 var view_d=foot_d if on_foot else d
 for it in items:
  if is_instance_valid(it.node):
   it.node.visible=not it.done and (on_foot or float(it.d)>=view_d-0.8 or float(it.d)<view_d-8.0)
 var desired=focus+Vector3(0,2.85,-5.7).rotated(Vector3.UP,heading)
 if on_foot:desired=focus+Vector3(0,2.0,-3.3).rotated(Vector3.UP,heading)
 if camera_first:camera.position=desired;camera_first=false
 else:camera.position=camera.position.lerp(desired,1.0-exp(-dt*6.0))
 camera.look_at(focus+Vector3.UP*0.65+Vector3(0,0,2.2).rotated(Vector3.UP,heading),Vector3.UP)
 if burst_timer>0:
  burst_timer-=dt;flash.light_energy=maxf(0,burst_timer*8)
 else:flash.light_energy=0

func set_graphics(profile:int)->void:
 graphic_profile=profile
 if is_instance_valid(sun):sun.shadow_enabled=profile<3;sun.directional_shadow_max_distance=75 if profile==0 else 38
 if is_instance_valid(env):env.environment.glow_enabled=profile<2

