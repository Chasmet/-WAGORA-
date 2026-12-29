extends Control
const WorldScript=preload("res://game/World.gd")
const Chapters=preload("res://game/Chapters.gd")
const Saves=preload("res://game/SaveStore.gd")
const VERSION="0.1.2"
const GAME_FRACTION=0.59
const RELEASE_API="https://api.github.com/repos/Chasmet/-WAGORA-/releases/latest"
const LOGO=preload("res://assets/ui/assets/WAGORA-Logo.png")
const ART=preload("res://assets/ui/assets/WAGORA-Illustration-Accueil.png")
const GOLD=Color("#d4ae77")
const INK=Color("#0b262d")
const CREAM=Color("#f8e6c6")
const MUTED=Color("#a8c8c8")
var stack:Control
var home:Control
var game_view:SubViewportContainer
var sub:SubViewport
var dash:PanelContainer
var overlay:ColorRect
var modal:VBoxContainer
var world:Node3D
var status_label:Label
var objective_label:Label
var chapter_label:Label
var speed_label:Label
var nim_bar:ProgressBar
var life_bar:ProgressBar
var coins_label:Label
var mode_button:Button
var interact_button:Button
var action_buttons:Array[Button]=[]
var last_gate_hint=false
var accel_button:Button
var brake_button:Button
var left_button:Button
var right_button:Button
var update_status:Label
var update_button:Button
var update_req:HTTPRequest
var latest_url=""
var update_check_busy=false
var settings={"graphics":0,"fps":60,"adaptive":true,"effects":false,"assist":true,"vibrate":true,"music":70,"sfx":90,"auto_update":true,"lang":0}
var running=false
var paused=false
var mode_foot=false
var cinematic=false
var cut_time=0.0
var cut_end=false
var finale=false
var cut_label:Label
var cut_panel:PanelContainer
var cut_skip:Button
var ch=0
var slot=1
var d=3.0
var speed=0.0
var health=100.0
var energy=100.0
var coins=0
var relays=0
var repaired:Array=[]
var defeated:Array=[]
var collected:Array=[]
var junction_choice=0
var foot_d=3.0
var foot_side=2.0
var jump_timer=0.0
var jump_value=0.0
var pulse=0.0
var boss_hp=3
var boss_ready=false
var stage_message=""
var stage_message_time=0.0
var time_elapsed=0.0
var save_clock=0.0
var render_check_time=0.0
var fps_low_time=0.0
var council:Node3D
var council_cam:Camera3D
var qa_mode=false
var stage=-1
var ambient:AudioStreamPlayer
var wheels:AudioStreamPlayer
var fx:AudioStreamPlayer
var update_clock=0.0
var held_touches:Dictionary={}
var game_completed=false

func _ready()->void:
 qa_mode=OS.get_cmdline_user_args().has("--qa")
 load_settings()
 theme=make_theme()
 stack=Control.new();add_child(stack);stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 make_home()
 make_game()
 make_overlay()
 make_cinematic_ui()
 setup_audio()
 show_home()
 update_req=HTTPRequest.new();add_child(update_req);update_req.timeout=12.0
 update_req.request_completed.connect(_update_result)
 if settings.auto_update and not qa_mode:call_deferred("check_update")
 if qa_mode: call_deferred("_qa")
func setup_audio()->void:
 ambient=AudioStreamPlayer.new();ambient.stream=load("res://game/audio/wind.wav");add_child(ambient)
 wheels=AudioStreamPlayer.new();wheels.stream=load("res://game/audio/wheels.wav");add_child(wheels)
 fx=AudioStreamPlayer.new();add_child(fx)
 ambient.finished.connect(func():
  if running:ambient.play()
 )
 wheels.finished.connect(func():
  if running:wheels.play()
 )
func sfx(name:String)->void:
 if not is_instance_valid(fx):return
 fx.stream=load("res://game/audio/"+name+".wav");fx.volume_db=linear_to_db(maxf(0.001,float(settings.sfx)/100));fx.play()
func _input(event:InputEvent)->void:
 if event is InputEventScreenTouch:
  if event.pressed and running and not paused and not cinematic:
   for item in [["accel",accel_button],["brake",brake_button],["left",left_button],["right",right_button]]:
    if is_instance_valid(item[1]) and item[1].get_global_rect().has_point(event.position):
     held_touches[event.index]=item[0];break
  elif not event.pressed:held_touches.erase(event.index)
func make_theme()->Theme:
 var t=Theme.new();t.set_default_font_size(15)
 t.set_color("font_color","Label",CREAM)
 for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:t.set_color(state,"Button",CREAM)
 t.set_color("font_disabled_color","Button",Color("#789092"))
 for state in ["normal","hover","pressed","disabled","focus"]:
  var s=StyleBoxFlat.new();s.bg_color=Color("#24494e") if state=="normal" else Color("#385f60") if state in ["hover","focus"] else Color("#143234")
  s.border_color=GOLD if state!="disabled" else Color("#5d665e");s.set_border_width_all(1);s.set_corner_radius_all(9);s.content_margin_left=8;s.content_margin_right=8;s.content_margin_top=7;s.content_margin_bottom=7
  t.set_stylebox(state,"Button",s)
 t.set_color("font_color","CheckButton",CREAM);t.set_color("font_color","CheckBox",CREAM)
 return t
func label(text:String,sz:int=15,color:Color=CREAM,align:int=HORIZONTAL_ALIGNMENT_LEFT)->Label:
 var l=Label.new();l.text=text;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",color);l.horizontal_alignment=align;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;return l
func style(fill:Color=INK,border:Color=GOLD,radius:int=12)->StyleBoxFlat:
 var s=StyleBoxFlat.new();s.bg_color=fill;s.border_color=border;s.set_border_width_all(1);s.set_corner_radius_all(radius)
 s.content_margin_left=12;s.content_margin_right=12;s.content_margin_top=10;s.content_margin_bottom=10
 return s
func button(text:String,action:Callable=Callable(),height:int=48,primary:bool=false)->Button:
 var b=Button.new();b.text=text;b.custom_minimum_size=Vector2(0,height);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.focus_mode=Control.FOCUS_NONE
 if primary:
  b.add_theme_stylebox_override("normal",style(Color("#d8b27b"),GOLD,10));b.add_theme_stylebox_override("pressed",style(Color("#bf8b50"),GOLD,10))
  b.add_theme_color_override("font_color",INK);b.add_theme_color_override("font_pressed_color",INK)
  b.add_theme_font_size_override("font_size",19)
 if action.is_valid():b.pressed.connect(action)
 return b
func vbox(parent:Node,spacing:int=8)->VBoxContainer:
 var b=VBoxContainer.new();b.add_theme_constant_override("separation",spacing);parent.add_child(b);return b
func hbox(parent:Node,spacing:int=8)->HBoxContainer:
 var b=HBoxContainer.new();b.add_theme_constant_override("separation",spacing);parent.add_child(b);return b
func full_texture(parent:Control,tex:Texture2D)->TextureRect:
 var n=TextureRect.new();n.texture=tex;n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED;n.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(n);n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);return n
func make_home()->void:
 home=Control.new();stack.add_child(home);home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 full_texture(home,ART)
 var logo=TextureRect.new();logo.texture=LOGO;logo.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;logo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;home.add_child(logo)
 logo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);logo.offset_left=10;logo.offset_right=-10;logo.offset_top=0;logo.offset_bottom=286
 var panel=PanelContainer.new();home.add_child(panel);panel.anchor_left=0.05;panel.anchor_right=0.95;panel.anchor_top=0.70;panel.anchor_bottom=0.96
 panel.add_theme_stylebox_override("panel",style(Color("#0c2930"),GOLD,18))
 var col=vbox(panel,9)
 col.add_child(label("MENU PRINCIPAL",13,GOLD,HORIZONTAL_ALIGNMENT_CENTER))
 var cbtn=button("CONTINUER",continue_game,62,true);cbtn.name="Continue";col.add_child(cbtn)
 var row=hbox(col);row.add_child(button("Nouvelle partie",func():slots(true)));row.add_child(button("Sauvegardes",func():slots(false)))
 col.add_child(button("Réglages",show_settings,49))
 col.add_child(label("SYNC 30 NUMÉRIQUE • APERÇU "+VERSION,11,MUTED,HORIZONTAL_ALIGNMENT_CENTER))
# HUD labels must never wrap into one letter per line. All text outside HUD can still wrap.
func hud_label(value:String,sz:int,color:Color=CREAM,align:int=HORIZONTAL_ALIGNMENT_LEFT)->Label:
 var l=label(value,sz,color,align)
 l.autowrap_mode=TextServer.AUTOWRAP_OFF
 l.clip_text=true
 l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 return l
func meter(parent:Node,title:String,color:Color)->ProgressBar:
 var row=hbox(parent,7)
 var name_label=hud_label(title,13,CREAM);name_label.custom_minimum_size=Vector2(70,20);row.add_child(name_label)
 var bar=ProgressBar.new();bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL;bar.custom_minimum_size.y=14;bar.max_value=100;bar.value=100;bar.show_percentage=false;row.add_child(bar)
 var fill=StyleBoxFlat.new();fill.bg_color=color;fill.set_corner_radius_all(7)
 var back=StyleBoxFlat.new();back.bg_color=Color("#142d33");back.border_color=Color("#456068");back.set_border_width_all(1);back.set_corner_radius_all(7)
 bar.add_theme_stylebox_override("fill",fill);bar.add_theme_stylebox_override("background",back)
 return bar
func drive_button(value:String,action:Callable,height:int,fill:Color,border:Color)->Button:
 var b=button(value,action,height);b.add_theme_font_size_override("font_size",17);b.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var normal=style(fill,border,12);normal.content_margin_left=3;normal.content_margin_right=3
 b.add_theme_stylebox_override("normal",normal)
 var pressed=style(fill.lightened(0.20),border.lightened(0.3),12);pressed.content_margin_left=3;pressed.content_margin_right=3
 b.add_theme_stylebox_override("pressed",pressed)
 return b
func make_game()->void:
 game_view=SubViewportContainer.new();stack.add_child(game_view);game_view.anchor_right=1;game_view.anchor_bottom=GAME_FRACTION;game_view.stretch=true;game_view.mouse_filter=Control.MOUSE_FILTER_IGNORE
 sub=SubViewport.new();sub.name="Monde3D";sub.size=Vector2i(540,566);sub.render_target_update_mode=SubViewport.UPDATE_ALWAYS;sub.own_world_3d=true;game_view.add_child(sub)
 dash=PanelContainer.new();dash.name="TableauDeBord";stack.add_child(dash);dash.anchor_top=GAME_FRACTION;dash.anchor_right=1;dash.anchor_bottom=1
 var dashboard_style=style(INK,GOLD,0);dashboard_style.content_margin_top=8;dashboard_style.content_margin_bottom=8;dashboard_style.content_margin_left=12;dashboard_style.content_margin_right=12
 dash.add_theme_stylebox_override("panel",dashboard_style);dash.clip_contents=true
 var col=vbox(dash,5)
 var row=hbox(col,12)
 var gauges=VBoxContainer.new();gauges.size_flags_horizontal=Control.SIZE_EXPAND_FILL;gauges.add_theme_constant_override("separation",3);row.add_child(gauges)
 life_bar=meter(gauges,"SILLAGE",Color("#7fc59b"))
 nim_bar=meter(gauges,"NIM",Color("#c1a8ff"))
 var speed_col=VBoxContainer.new();speed_col.custom_minimum_size.x=125;speed_col.add_theme_constant_override("separation",0);row.add_child(speed_col)
 speed_label=hud_label("0 km/h",23,GOLD,HORIZONTAL_ALIGNMENT_RIGHT);speed_label.custom_minimum_size.y=27;speed_col.add_child(speed_label)
 coins_label=hud_label("0 pièces",13,MUTED,HORIZONTAL_ALIGNMENT_RIGHT);speed_col.add_child(coins_label)
 chapter_label=hud_label("CHAPITRE 01",12,GOLD);chapter_label.custom_minimum_size.y=17;col.add_child(chapter_label)
 objective_label=hud_label("Gare de Verrebois",18);objective_label.custom_minimum_size.y=23;col.add_child(objective_label)
 status_label=label("Préparez le départ.",13,MUTED);status_label.custom_minimum_size.y=36;status_label.max_lines_visible=2;status_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;col.add_child(status_label)
 var controls=hbox(col,7);controls.size_flags_vertical=Control.SIZE_EXPAND_FILL
 left_button=drive_button("◀\nGauche",Callable(),68,Color("#24494e"),GOLD);left_button.name="Gauche";controls.add_child(left_button)
 right_button=drive_button("▶\nDroite",Callable(),68,Color("#24494e"),GOLD);right_button.name="Droite";controls.add_child(right_button)
 brake_button=drive_button("▼\nFreiner",Callable(),68,Color("#683c35"),Color("#d0a67b"));brake_button.name="Freiner";controls.add_child(brake_button)
 accel_button=drive_button("▲\nAccélérer",Callable(),68,Color("#235742"),Color("#98c69d"));accel_button.name="Accelerer";controls.add_child(accel_button)
 left_button.button_down.connect(func():
  if not mode_foot:choose_branch(-1)
 )
 right_button.button_down.connect(func():
  if not mode_foot:choose_branch(1)
 )
 var actions=hbox(col,7);actions.size_flags_vertical=Control.SIZE_EXPAND_FILL
 var jump_btn=drive_button("Franchir",do_jump,52,Color("#24494e"),GOLD);jump_btn.name="Franchir";actions.add_child(jump_btn)
 var rb=drive_button("Résonance",resonate,52,Color("#42335d"),Color("#b4a1ed"));rb.name="Resonance";actions.add_child(rb)
 interact_button=drive_button("Agir",interact,52,Color("#54472c"),GOLD);interact_button.name="Agir";actions.add_child(interact_button)
 mode_button=drive_button("À pied",toggle_foot,52,Color("#24494e"),GOLD);mode_button.name="ModePied";actions.add_child(mode_button)
 action_buttons=[jump_btn,rb,interact_button,mode_button]
 var nav=hbox(col,7)
 for item in [["Carte",show_map],["Sac",show_bag],["Pause",show_pause]]:
  var b=button(item[0],item[1],43);b.name=item[0];b.add_theme_font_size_override("font_size",16);nav.add_child(b);action_buttons.append(b)
func make_overlay()->void:
 overlay=ColorRect.new();stack.add_child(overlay);overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);overlay.color=Color(0.015,0.07,0.09,0.86);overlay.hide()
func open_modal(title:String)->VBoxContainer:
 for child in overlay.get_children():overlay.remove_child(child);child.queue_free()
 overlay.show();paused=true;held_touches.clear()
 var panel=PanelContainer.new();overlay.add_child(panel);panel.anchor_left=0.055;panel.anchor_right=0.945;panel.anchor_top=0.09;panel.anchor_bottom=0.91;panel.add_theme_stylebox_override("panel",style(INK,GOLD,18))
 var body=vbox(panel,8)
 var head=hbox(body);var t=label(title,23);t.size_flags_horizontal=Control.SIZE_EXPAND_FILL;head.add_child(t);var b=button("×",close_modal,45);b.custom_minimum_size.x=48;b.size_flags_horizontal=Control.SIZE_SHRINK_END;head.add_child(b)
 var scroll=ScrollContainer.new();body.add_child(scroll);scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 modal=VBoxContainer.new();modal.size_flags_horizontal=Control.SIZE_EXPAND_FILL;modal.add_theme_constant_override("separation",9);scroll.add_child(modal)
 return modal
func close_modal()->void:
 overlay.hide();paused=false
func show_home()->void:
 running=false;paused=false;cinematic=false;finale=false;held_touches.clear()
 if is_instance_valid(ambient):ambient.stop()
 if is_instance_valid(wheels):wheels.stop()
 home.show();game_view.hide();dash.hide();overlay.hide()
 if cut_panel:cut_panel.hide()
 var cbtn=home.find_child("Continue",true,false) as Button
 if cbtn:
  var s=Saves.latest();cbtn.disabled=s==0
  cbtn.text="CONTINUER" if s==0 else "CONTINUER · "+Chapters.STATIONS[clampi(int(Saves.load_slot(s).get("chapter",0)),0,9)]
 if is_instance_valid(world):sub.remove_child(world);world.queue_free();world=null
 if is_instance_valid(council):sub.remove_child(council);council.queue_free();council=null
func continue_game()->void:
 var s=Saves.latest()
 if s>0:start_game(s,Saves.load_slot(s))
func slots(new_game:bool)->void:
 var m=open_modal("Nouvelle partie" if new_game else "Sauvegardes")
 m.add_child(label("Choisissez l'un des dix emplacements.",13,MUTED))
 for i in range(1,11):
  var data=Saves.load_slot(i)
  var name="Emplacement %02d · Libre"%i if data.is_empty() else "Emplacement %02d · %s"%[i,Chapters.TITLES[clampi(int(data.get("chapter",0)),0,9)]]
  var b=button(name,func():
   if new_game and not data.is_empty():
    var pop=open_modal("Remplacer cette partie ?")
    pop.add_child(label("Seul l'emplacement %d sera remplacé."%i))
    pop.add_child(button("Confirmer",func():start_game(i,{}),52));pop.add_child(button("Annuler",func():slots(true)))
   else:start_game(i,{} if new_game else data)
  ,55)
  b.disabled=not new_game and data.is_empty()
  m.add_child(b)
func load_settings()->void:
 var cf=ConfigFile.new()
 if cf.load("user://wagora-settings.cfg")==OK:
  for k in settings:settings[k]=cf.get_value("settings",k,settings[k])
func store_settings()->void:
 var cf=ConfigFile.new()
 for k in settings:cf.set_value("settings",k,settings[k])
 cf.save("user://wagora-settings.cfg")
func apply_settings()->void:
 Engine.max_fps=int(settings.fps)
 if sub:
  sub.scaling_3d_scale=[1.0,0.9,0.78,0.66][clampi(int(settings.graphics),0,3)]
  sub.msaa_3d=Viewport.MSAA_4X if int(settings.graphics)==0 else Viewport.MSAA_2X if int(settings.graphics)==1 else Viewport.MSAA_DISABLED
 if is_instance_valid(world):world.set_graphics(int(settings.graphics))
 store_settings()
func show_settings()->void:
 var m=open_modal("Réglages")
 m.add_child(label("GRAPHISMES",13,GOLD))
 var row=hbox(m);var l=label("Qualité graphique");l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(l)
 var q=OptionButton.new()
 for n in ["Ultra","Élevée","Équilibrée","Performance"]:q.add_item(n)
 q.selected=int(settings.graphics);row.add_child(q);q.item_selected.connect(func(id):settings.graphics=id;apply_settings())
 row=hbox(m);l=label("Images par seconde");l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(l)
 var fps=OptionButton.new();fps.add_item("30 FPS",30);fps.add_item("60 FPS",60);fps.selected=0 if int(settings.fps)==30 else 1;row.add_child(fps)
 fps.item_selected.connect(func(i):settings.fps=fps.get_item_id(i);apply_settings())
 for pair in [["Résolution adaptative","adaptive"],["Effets réduits","effects"],["Conduite assistée","assist"],["Vibrations","vibrate"]]:
  var cb=CheckButton.new();cb.text=pair[0];cb.button_pressed=bool(settings[pair[1]]);m.add_child(cb);cb.toggled.connect(func(on):settings[pair[1]]=on;store_settings())
 m.add_child(label("AUDIO",13,GOLD))
 for pair in [["Ambiance","music"],["Effets sonores","sfx"]]:
  row=hbox(m);l=label(pair[0]);l.custom_minimum_size.x=145;row.add_child(l);var sl=HSlider.new();sl.max_value=100;sl.value=float(settings[pair[1]]);sl.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(sl);sl.value_changed.connect(func(v):settings[pair[1]]=v;store_settings())
 m.add_child(label("MISES À JOUR",13,GOLD));m.add_child(label("Version actuelle : "+VERSION,14))
 var au=CheckButton.new();au.text="Vérification automatique";au.button_pressed=bool(settings.auto_update);m.add_child(au);au.toggled.connect(func(on):settings.auto_update=on;store_settings())
 update_status=label("Canal GitHub Releases · "+("Vérification en cours…" if update_check_busy else "Vérifiez les mises à jour."),13,MUTED);m.add_child(update_status);m.add_child(button("Vérifier les mises à jour",check_update,49))
 update_button=button("Ouvrir le téléchargement",func():
  if latest_url.begins_with("https://github.com/Chasmet/-WAGORA-/releases/"):OS.shell_open(latest_url)
 ,49);update_button.visible=not latest_url.is_empty();m.add_child(update_button)
 m.add_child(label("L'installation Android reste soumise à votre confirmation. Aucun jeton requis.",11,MUTED))
func newer(a:String,b:String)->bool:
 var x=a.trim_prefix("v").split(".");var y=b.trim_prefix("v").split(".")
 for i in range(3):
  var xi=int(x[i]) if i<x.size() else 0;var yi=int(y[i]) if i<y.size() else 0
  if xi!=yi:return xi>yi
 return false
func check_update()->void:
 if update_check_busy:return
 update_check_busy=true
 if is_instance_valid(update_status):update_status.text="Vérification en cours…"
 var err=update_req.request(RELEASE_API,["Accept: application/vnd.github+json","User-Agent: WAGORA/"+VERSION])
 if err!=OK:
  update_check_busy=false
  if is_instance_valid(update_status):update_status.text="Connexion indisponible."
func _update_result(result:int,code:int,_headers:PackedStringArray,body:PackedByteArray)->void:
 update_check_busy=false
 latest_url=""
 var msg="Impossible de joindre le canal de mise à jour."
 if result==HTTPRequest.RESULT_SUCCESS:
  if code==404:msg="Aucune version publique publiée."
  elif code==200:
   var data=JSON.parse_string(body.get_string_from_utf8())
   if data is Dictionary:
    var tag=String(data.get("tag_name",""))
    if not newer(tag,VERSION):msg="Application à jour."
    else:
     msg="Nouvelle version "+tag+" ; aucun APK compatible."
     for asset in data.get("assets",[]):
      var url=String(asset.get("browser_download_url",""))
      if String(asset.get("name","")).ends_with(".apk") and url.begins_with("https://github.com/Chasmet/-WAGORA-/releases/download/"):
       latest_url=url;msg="Nouvelle version disponible : "+tag;break
 if is_instance_valid(update_status):update_status.text=msg
 if is_instance_valid(update_button):update_button.visible=not latest_url.is_empty()

func show_map()->void:
 var m=open_modal("Carte des voies")
 for i in range(10):
  var n=label("%02d • %s%s"%[i+1,Chapters.TITLES[i]," · Ici" if i==ch else ""],15,CREAM if i<=ch else MUTED);m.add_child(n)
 m.add_child(button("Retour",close_modal))
func show_bag()->void:
 var m=open_modal("Sac du Sillage");m.add_child(label("%d pièces des Voies"%coins,20,GOLD));m.add_child(label("%d / 4 relais restaurés"%relays));m.add_child(label("Énergie de Nim : %d %%"%int(energy)));m.add_child(button("Réparer Sillage · 5 pièces",func():
  if coins>=5:coins-=5;health=minf(100,health+35);save_game();show_bag()
  else:notify("Pas assez de pièces. Collectez les pièces des Voies.")
  ,54));m.add_child(button("Retour",close_modal))
func show_pause()->void:
 var m=open_modal("Pause");m.add_child(button("Reprendre",close_modal,56,true));m.add_child(button("Sauvegarder",func():save_game();close_modal();notify("Partie sauvegardée.")));m.add_child(button("Réglages",show_settings));m.add_child(button("Retour à l'accueil",func():save_game();show_home()))
func start_game(s:int,data:Dictionary,keep_coins:bool=false)->void:
 slot=s;ch=clampi(int(data.get("chapter",0)),0,9);d=float(data.get("distance",3));coins=int(data.get("coins",0));health=float(data.get("health",100));energy=float(data.get("energy",100))
 collected=data.get("collected",[]);repaired=data.get("repaired",[]);defeated=data.get("defeated",[]);relays=repaired.size();boss_hp=int(data.get("boss_hp",3));boss_ready=false
 speed=0;mode_foot=false;stage=-1;junction_choice=0;running=false;finale=false;game_completed=bool(data.get("completed",false));held_touches.clear()
 home.hide();overlay.hide();game_view.show();dash.show();cut_panel.hide()
 if is_instance_valid(world):sub.remove_child(world);world.queue_free()
 if is_instance_valid(council):sub.remove_child(council);council.queue_free();council=null
 world=WorldScript.new();sub.add_child(world);world.create(ch,clampi(int(settings.graphics),0,3))
 d=clampf(d,3,world.total-14)
 for i in range(world.items.size()):
  if i in collected:world.items[i].done=true;world.items[i].node.hide()
 for i in range(world.gates.size()):
  if i in repaired:world.gates[i].done=true;world.gates[i].node.hide()
 for i in range(world.enemies.size()):
  if i in defeated:world.enemies[i].done=true;world.enemies[i].node.hide()
 apply_settings();running=true;paused=false;ambient.play();wheels.play();world.update_scene(d,0,0,false,0,0,d,2)
 set_mode_labels();refresh_hud()
 if data.is_empty():begin_cut(false)
 save_game()
func save_game()->void:
 if not running:return
 Saves.save(slot,{"chapter":ch,"distance":d,"coins":coins,"health":health,"energy":energy,"collected":collected,"repaired":repaired,"defeated":defeated,"boss_hp":boss_hp,"completed":game_completed})
func choose_branch(side:int)->void:
 if not running:return
 if d>=world.branch_start-28 and d<=world.branch_start+1:
  junction_choice=side;notify("Aiguillage "+("gauche" if side<0 else "droite")+" sélectionné.")
 else:notify("Aucun aiguillage à proximité.")
func do_jump()->void:
 if not running or paused or cinematic:return
 if jump_timer<=0:jump_timer=0.75
func toggle_foot()->void:
 if not running or paused or cinematic:return
 if not mode_foot:
  if speed>0.8:notify("Freinez avant de descendre.");return
  mode_foot=true;foot_d=d;foot_side=2.1
 else:
  if absf(foot_d-d)>4.0:notify("Rapprochez-vous du Sillage.");return
  mode_foot=false
 set_mode_labels()
func set_mode_labels()->void:
 mode_button.text="Wagon" if mode_foot else "À pied";accel_button.text="▲\nAvancer" if mode_foot else "▲\nAccélérer";brake_button.text="▼\nReculer" if mode_foot else "▼\nFreiner"
func notify(s:String)->void:
 stage_message=s;stage_message_time=3.8
func resonate()->void:
 if not running or paused or cinematic:return
 if energy<18:notify("Nim récupère son énergie.");return
 energy-=18;pulse=1.5;sfx("pulse")
 var action_d=foot_d if mode_foot else d
 world.play_animation(world.nim_model,"Nim_Defensive_Attack",false);world.burst(world.position_at(action_d+2),not settings.effects)
 if boss_ready:
  if relays<4:notify("Les quatre relais doivent être restaurés.");return
  boss_hp-=1;notify("Résonance du relais : %d / 3"%maxi(0,3-boss_hp))
  world.play_animation(world.boss,"B%02d_Hit_Reaction"%(ch+1),false)
  if boss_hp<=0:
   world.play_animation(world.boss,"B%02d_Defeat"%(ch+1),false)
   begin_cut(true);return
 else:notify("Nim pulse et protège Sillage.")
func interact()->void:
 if not running or paused or cinematic:return
 var pos=foot_d if mode_foot else d
 for i in range(world.gates.size()):
  var g=world.gates[i]
  if not g.done and absf(pos-float(g.d))<7.5 and speed<3:
   g.done=true;g.node.hide();repaired.append(i);relays+=1;coins+=3;sfx("pulse");health=minf(100,health+8);notify("Relais %d / 4 restauré."%relays);world.burst(world.position_at(pos),not settings.effects);save_game();return
 if boss_ready:resonate();return
 if speed<1:save_game();notify("Point de passage sauvegardé.")
 else:notify("Ralentissez pour agir.")
func make_cinematic_ui()->void:
 cut_panel=PanelContainer.new();stack.add_child(cut_panel);cut_panel.anchor_left=0.03;cut_panel.anchor_right=0.97;cut_panel.anchor_top=0.68;cut_panel.anchor_bottom=0.97
 cut_panel.add_theme_stylebox_override("panel",style(Color("#0a2028"),GOLD,10))
 var col=vbox(cut_panel,12);cut_label=label("",19,CREAM,HORIZONTAL_ALIGNMENT_CENTER);cut_label.size_flags_vertical=Control.SIZE_EXPAND_FILL;col.add_child(cut_label);cut_skip=button("Passer",finish_cut,54);col.add_child(cut_skip);cut_panel.hide()
func begin_cut(ending:bool)->void:
 cinematic=true;cut_time=0;cut_end=ending;speed=0;dash.hide();game_view.anchor_bottom=1.0;cut_panel.show();cut_skip.text="Passer"
 cut_label.text=("Kovi — La voie est libérée. Nim, allons plus loin !" if ending else "Chapitre %02d • %s\n\n%s"%[ch+1,Chapters.TITLES[ch],Chapters.GOALS[ch]])
func finish_cut()->void:
 if finale:save_game();show_home();return
 if cut_end:
  if ch==9:game_completed=true;save_game();show_council();return
  start_game(slot,{"chapter":ch+1,"distance":3,"coins":coins,"health":100,"energy":100});return
 cinematic=false;cut_panel.hide();dash.show();game_view.anchor_bottom=GAME_FRACTION;world.camera_first=true;refresh_hud();save_game()
func show_council()->void:
 # Real GLB room and five separate V2 models; prototype final native 3D sequence.
 finale=true;cinematic=true;cut_time=0;cut_panel.show();dash.hide();game_view.anchor_bottom=1
 if is_instance_valid(world):sub.remove_child(world);world.queue_free();world=null
 council=Node3D.new();sub.add_child(council)
 var helper=WorldScript.new();council.add_child(helper)
 helper.spawn_asset("res://assets/glb/orbital/WAGORA-Elytron-Salle-du-Conseil-animated.glb",council,Vector3.ZERO,0,Vector3.ONE,"Ambiance")
 var leaders=["Veyran","Dorian-Vale","Sareth","Odran","Malken"]
 for i in range(5):
  var p=Vector3(-3.2+float(i)*1.6,0.24,-3.3+absf(float(i)-2)*0.4)
  helper.spawn_asset("res://assets/glb/council/WAGORA-Conseil-%s-V2-Visage-animated.glb"%leaders[i],council,p,0,Vector3.ONE,"Idle")
 var lamp=DirectionalLight3D.new();lamp.rotation_degrees=Vector3(-32,40,0);lamp.light_energy=1.8;council.add_child(lamp)
 var fill=OmniLight3D.new();fill.position=Vector3(0,3,2);fill.omni_range=15;fill.light_color=Color("#7fe2ff");fill.light_energy=2.2;council.add_child(fill)
 var en=WorldEnvironment.new();en.environment=Environment.new();en.environment.background_mode=Environment.BG_COLOR;en.environment.background_color=Color("#061526");en.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;en.environment.ambient_light_color=Color("#83b8d5");en.environment.ambient_light_energy=0.5;council.add_child(en)
 council_cam=Camera3D.new();council.add_child(council_cam);council_cam.position=Vector3(0,2.4,5.5);council_cam.look_at(Vector3(0,1.3,-3));council_cam.current=true
 cut_label.text="Élytron — En orbite autour de la Terre\nVeyran : « Impossible ! Le Projet Renaissance devait réussir ! »";cut_skip.text="Terminer"
func refresh_hud()->void:
 if not is_instance_valid(world):return
 chapter_label.text="CHAPITRE %02d • %s"%[ch+1,Chapters.TITLES[ch]]
 objective_label.text="Restaurer les relais %d/4"%relays if not boss_ready else "Gardien : résonance %d/3"%maxi(0,3-boss_hp)
 speed_label.text="%d km/h"%roundi(speed*3.6) if not mode_foot else "À PIED"
 life_bar.value=health;nim_bar.value=energy;coins_label.text="%d pièces"%coins
 var nearest=world.total-d
 for g in world.gates:
  if not g.done:nearest=minf(nearest,absf(float(g.d)-d))
 var can_act=false
 for g in world.gates:
  if not g.done and absf((foot_d if mode_foot else d)-float(g.d))<7.5 and speed<3:
   can_act=true;break
 interact_button.text="Agir !" if can_act else "Agir"
 interact_button.add_theme_color_override("font_color",Color("#fff0ae") if can_act else CREAM)
 status_label.text="Signal fermé : appuie sur AGIR pour ouvrir la voie." if can_act else stage_message if stage_message_time>0 else "%s · Objectif %d m"%[Chapters.STATIONS[ch],roundi(nearest)]
func _process(dt:float)->void:
 if settings.auto_update and not qa_mode:
  update_clock+=dt
  if update_clock>=900.0:
   update_clock=0.0;check_update()
 if is_instance_valid(ambient):
  ambient.volume_db=linear_to_db(maxf(0.001,float(settings.music)/100))*1.0-6
  wheels.volume_db=linear_to_db(maxf(0.001,float(settings.sfx)/100*clampf(speed/14,0,1)))-8
  wheels.pitch_scale=0.65+clampf(speed/17,0,1)*0.7
 if not running or paused:return
 if finale:
  cut_time+=dt
  if cut_time>5:cut_label.text="Dorian Vale : « Cette créature a sauvé la Terre. Le Conseil n'en restera pas là. »"
  if cut_time>10:cut_label.text="Le Conseil des Cinq exige des comptes.\nÀ suivre — WAGORA II."
  if is_instance_valid(council_cam):council_cam.position.x=sin(cut_time*0.17)*1.0;council_cam.look_at(Vector3(0,1.3,-3))
  return
 if not is_instance_valid(world):return
 if cinematic:
  cut_time+=dt
  world.update_scene(d,0,dt,false,0,0,d,2,true)
  if cut_time<7:
   world.camera.position=world.wagon.position+Vector3(sin(cut_time*0.24)*3.1,2.4,-5.0).rotated(Vector3.UP,world.heading_at(d))
   world.camera.look_at(world.wagon.position+Vector3.UP*0.6)
  if cut_time>5 and not cut_end:cut_label.text="Nim : « Suivons la lumière des relais. Le monde compte sur nous. »"
  if cut_time>10:finish_cut()
  return
 time_elapsed+=dt;stage_message_time=maxf(0,stage_message_time-dt);energy=minf(100,energy+dt*4);pulse=maxf(0,pulse-dt)
 if jump_timer>0:jump_timer=maxf(0,jump_timer-dt);jump_value=sin(jump_timer/0.75*PI)*0.72
 else:jump_value=0
 var accel=held_touches.values().has("accel") or accel_button.button_pressed or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
 var brake=held_touches.values().has("brake") or brake_button.button_pressed or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
 var left=held_touches.values().has("left") or left_button.button_pressed or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
 var right=held_touches.values().has("right") or right_button.button_pressed or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
 if mode_foot:
  foot_d=clampf(foot_d+(float(accel)-float(brake))*3.2*dt,maxf(0,d-8),minf(world.total,d+8))
  foot_side=clampf(foot_side+(float(right)-float(left))*2.5*dt,-4.5,4.5)
  world.play_animation(world.foot_model,"Kovi_Walk" if accel or brake or left or right else "Kovi_Idle_Breathe")
 else:
  if left and junction_choice!=-1 and d>=world.branch_start-28 and d<=world.branch_start+1:choose_branch(-1)
  elif right and junction_choice!=1 and d>=world.branch_start-28 and d<=world.branch_start+1:choose_branch(1)
  if brake:speed=maxf(0,speed-dt*8.5)
  elif accel:speed=minf(17,speed+dt*3.9)
  else:speed=maxf(0,speed-dt*0.38)
  # Four gameplay gates require braking/interaction; collision damage is bounded and recoverable.
  var next_d=d+speed*dt
  for i in range(world.gates.size()):
   var g=world.gates[i]
   if not g.done and next_d>=float(g.d)-1.4 and d<=float(g.d):
    next_d=float(g.d)-1.4
    if speed>5:health=maxf(0,health-6);sfx("impact");world.burst(world.position_at(next_d),not settings.effects)
    speed=0;notify("Signal fermé · Agir pour restaurer le relais.");break
  d=minf(world.total-17,next_d)
  if d>=world.total-17.02:
   boss_ready=true;speed=0
   if stage_message_time<0.2:notify("Résonance : trois impulsions pour neutraliser le Gardien.")
  for i in range(world.enemies.size()):
   var e=world.enemies[i]
   if not e.done and absf(d-float(e.d))<1.6:
    e.done=true;defeated.append(i);e.node.hide()
    if jump_value<0.2 and pulse<=0:health=maxf(0,health-8);sfx("impact");speed*=0.60;world.burst(world.position_at(d),not settings.effects);notify("Attention, obstacle ! Nim peut vous protéger.")
    else:coins+=2;notify("Obstacle franchi.")
 var pd=foot_d if mode_foot else d;var ps=foot_side if mode_foot else world.bypass(d,junction_choice)
 for i in range(world.items.size()):
  var it=world.items[i]
  if not it.done and absf(pd-float(it.d))<1.6 and absf(ps-float(it.side))<1.15:
   it.done=true;collected.append(i);it.node.hide();coins+=int(it.value);sfx("collect")
 if health<=0:
  health=100;speed=0;notify("Sillage réparé au dernier passage. Continuez.")
 world.update_scene(d,speed,dt,mode_foot,world.bypass(d,junction_choice),jump_value,foot_d,foot_side,bool(settings.effects))
 var next_stage=min(4,int(d/world.total*5))
 if next_stage!=stage:stage=next_stage;save_game()
 save_clock+=dt
 if save_clock>15:save_clock=0;save_game()
 render_check_time+=dt
 if render_check_time>5:
  render_check_time=0
  if settings.adaptive and not qa_mode:
   var fps=Engine.get_frames_per_second();var target=int(settings.fps)
   if fps<target*0.8:sub.scaling_3d_scale=maxf(0.6,sub.scaling_3d_scale-0.1)
 refresh_hud()
func _notification(what:int)->void:
 if what==NOTIFICATION_APPLICATION_PAUSED:
  held_touches.clear()
  if running:save_game()
# Regression test for all eleven interactive controls and the HUD labels.
func qa_portrait()->void:
 var root=get_tree().root
 for screen in [Vector2i(540,960),Vector2i(540,1080),Vector2i(540,1200),Vector2i(540,1260)]:
  root.size=screen
  await get_tree().process_frame
  await get_tree().process_frame
  await get_tree().process_frame
  var viewport=get_viewport_rect()
  var panel=dash.get_global_rect()
  assert(panel.end.y<=viewport.end.y+2,"HUD exceeds viewport: "+str(panel)+" vs "+str(viewport))
  var tested:Array=[left_button,right_button,brake_button,accel_button]
  tested.append_array(action_buttons)
  for b in tested:
   var rect=b.get_global_rect()
   assert(b.is_visible_in_tree(),"hidden: "+str(b.name))
   assert(rect.size.y>=42 and rect.size.x>=64,"small: "+str(b.name)+" "+str(rect))
   assert(panel.grow(1).encloses(rect),"control clipped: "+str(b.name)+" "+str(rect)+" in "+str(panel))
   assert(viewport.grow(1).encloses(rect),"outside screen: "+str(b.name))
  for l in [chapter_label,objective_label,speed_label,coins_label]:
   assert(l.get_line_count()==1,"wrapped: "+l.text)
  print("PORTRAIT_PASS requested=",screen," viewport=",viewport.size," dashboard=",panel.size," minimum=",dash.get_combined_minimum_size()," controls=",tested.size()," accel=",accel_button.get_global_rect()," agir=",interact_button.get_global_rect())
 # Verify touch hit testing using actual onscreen button positions and gate progression.
 var t=InputEventScreenTouch.new();t.index=3;t.position=accel_button.get_global_rect().get_center();t.pressed=true
 var initial=d;_input(t);assert(held_touches.get(3,"")=="accel")
 for i in range(60):_process(1.0/60)
 assert(d>initial+1.0 and speed>3.0,"acceleration failed")
 t.pressed=false;_input(t);assert(not held_touches.has(3))
 d=float(world.gates[0].d)-1.4;speed=0;refresh_hud()
 assert(interact_button.text=="Agir !")
 interact_button.pressed.emit();assert(relays==1,"Agir unable to restore first relay")
 d=3;speed=0;repaired.clear();relays=0;world.gates[0].done=false;world.gates[0].node.show()
 var first_item=world.items[1].node as Node3D
 var bound=world.mesh_bounds(first_item)
 assert(bound.size.length()<0.85,"collectible oversized: "+str(bound.size))
 assert(world.fauna.get_child_count()>0,"fauna missing")
 print("TOUCH_RELAY_PASS distance=",d," item_bounds=",bound.size," fauna_children=",world.fauna.get_child_count())
func _qa()->void:
 await get_tree().process_frame
 print("QA: HOME, 10 save slots, renderer=",RenderingServer.get_current_rendering_method())
 assert(newer("v0.2.0",VERSION));assert(not newer("v0.1.2",VERSION))
 var report=[]
 for n in range(10):
  start_game(10,{"chapter":n,"distance":3,"coins":0});await get_tree().process_frame
  if cinematic:finish_cut()
  assert(is_instance_valid(world.wagon_model));assert(is_instance_valid(world.kovi_model));assert(is_instance_valid(world.nim_model));assert(is_instance_valid(world.boss))
  assert(world.segments.size()>=48);assert(world.items.size()==36);assert(world.enemies.size()==6);assert(world.gates.size()==4)
  assert(world.position_at(0).distance_to(world.position_at(8.01))>7.9)
  if n==0:await qa_portrait()
  d=float(world.gates[0].d)-1.4;speed=0;interact();assert(relays==1)
  toggle_foot();assert(mode_foot);toggle_foot();assert(not mode_foot)
  save_game();assert(Saves.load_slot(10).get("chapter")==n)
  report.append("CH%02d: %.1f m, %d segments, %d pièces/cadeaux, %d ennemis, boss OK."%[n+1,world.total,world.segments.size(),world.items.size(),world.enemies.size()])
  print(report[-1])
  show_home();await get_tree().process_frame
 start_game(10,{"chapter":9,"distance":3,"coins":0});await get_tree().process_frame
 if cinematic:finish_cut()
 for i in range(4):d=float(world.gates[i].d)-1.4;speed=0;interact()
 assert(relays==4)
 d=world.total-17;boss_ready=true;energy=100
 for i in range(3):resonate()
 assert(cinematic and cut_end and boss_hp==0)
 finish_cut();assert(finale and is_instance_valid(council))
 print("QA: Conseil V2, final, 4 relais, 3 résonances OK")
 finish_cut()
 print("WAGORA_QA_PASS ",report.size()," chapitres; résonance/relai/sauvegarde; 3 modèles principaux; 10 boss; Conseil")
 get_tree().quit(0)

