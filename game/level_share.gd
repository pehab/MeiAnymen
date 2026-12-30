extends RefCounted

const Art = preload("res://game/art.gd")
const SEND_PORT := 45833
const RECEIVE_PORT := 45834
const MAGIC := "MAL1"
const BACK := Rect2(40,26,174,62)
const SEND := Rect2(184,242,432,150)
const RECEIVE := Rect2(664,242,432,150)
const COPY := Rect2(184,425,432,80)
const PASTE := Rect2(664,425,432,80)
const STORE := Rect2(688,602,360,82)
const DISCARD := Rect2(232,602,360,82)
enum { CLOSED, MENU, FIND, LISTEN, SENDING, PREVIEW, REPLACE }
var state := CLOSED
var peer := PacketPeerUDP.new()
var ticket := ""
var address := ""
var message := ""
var original := []
var code := ""
var timeout := 0.0
var interval := 0.0
var nearby := {}


# Only the fixed 60 tile IDs cross the network. Never load a remote Godot resource.
func encode(tiles: Array) -> String:
	var data := Marshalls.raw_to_base64(PackedByteArray(tiles))
	return "MA1-"+data+"-"+data.sha256_text().left(8)


func decode(value: String,ed) -> Array:
	if value.length()!=93 or not value.begins_with("MA1-"): return []
	var data := value.substr(4,80)
	if value.substr(84)!="-"+data.sha256_text().left(8): return []
	for ch in data:
		if not "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".contains(ch): return []
	var tiles := Array(Marshalls.base64_to_raw(data))
	if tiles.size()!=60 or not tiles.all(ed.valid_tile): return []
	if tiles.count(10)!=1 or tiles.count(20)!=1: return []
	if not ed.problem(tiles).is_empty(): return []
	return tiles


func stop() -> void:
	if peer.is_bound(): peer.close()
	nearby.clear()
	interval = 0


func menu(info: String="") -> void:
	stop()
	state = MENU
	message = info


func start(receive: bool) -> void:
	stop()
	message = ""
	peer = PacketPeerUDP.new()
	if peer.bind(RECEIVE_PORT if receive else SEND_PORT,"0.0.0.0")!=OK:
		menu("WLAN nicht verfügbar. Verwende den Levelcode.")
		return
	peer.set_broadcast_enabled(true)
	ticket = Crypto.new().generate_random_bytes(8).hex_encode()
	timeout = 90
	state = LISTEN if receive else FIND


func local(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.contains(":"): return false
	var part := ip.split(".")
	return part.size()==4 and (part[0] in ["10","127"] or ip.begins_with("192.168.") or ip.begins_with("169.254.") or (part[0]=="172" and int(part[1])>=16 and int(part[1])<=31))


func transmit(ip: String,port: int,body: String) -> void:
	if peer.set_dest_address(ip,port)==OK:
		peer.put_packet((MAGIC+body).to_ascii_buffer())


func preview(value: String,ed) -> bool:
	var tiles := decode(value,ed)
	if tiles.is_empty():
		message = "Dieser Code enthält kein gültiges, lösbares Level."
		return false
	original = ed.cells
	ed.cells = tiles
	ed.note = "Vorschau   ·   Teste das Level oder speichere es auf Platz %d." % (ed.slot+1)
	state = PREVIEW
	code = value
	return true


func update(dt: float,ed,discovery: String="255.255.255.255") -> void:
	if not peer.is_bound(): return
	timeout-=dt
	interval-=dt
	if timeout<=0:
		if state in [PREVIEW,REPLACE]: stop()
		else: menu("Keine Bestätigung. Bitte noch einmal versuchen oder Code nutzen.")
		return
	if state==FIND:
		for id in nearby.keys():
			nearby[id].ttl-=dt
			if nearby[id].ttl<=0: nearby.erase(id)
	elif interval<=0:
		if state==LISTEN:
			transmit(discovery,SEND_PORT,"?"+ticket)
			interval = 0.8
		elif state==SENDING:
			transmit(address,RECEIVE_PORT,"!"+ticket+code)
			interval = 0.45
	for i in mini(12,peer.get_available_packet_count()):
		var raw := peer.get_packet()
		var ip := peer.get_packet_ip()
		var port := peer.get_packet_port()
		if raw.size() not in [21,114] or not local(ip): continue
		var text := raw.get_string_from_ascii()
		if not text.begins_with(MAGIC) or text.length()!=raw.size(): continue
		var id := text.substr(5,16)
		if not id.is_valid_hex_number(false): continue
		if state==FIND and port==RECEIVE_PORT and text==MAGIC+"?"+id:
			if nearby.has(id) or nearby.size()<3:
				nearby[id] = {"ip":ip,"ttl":4.0}
		elif state==SENDING and ip==address and port==RECEIVE_PORT and text==MAGIC+"+"+ticket:
			menu("Angekommen! Das andere Tablet zeigt jetzt die Vorschau.")
			return
		elif port==SEND_PORT and id==ticket and text[4]=="!" and raw.size()==114:
			var payload := text.substr(21)
			if state==LISTEN and preview(payload,ed):
				address = ip
				timeout = 4
			if state in [PREVIEW,REPLACE] and address==ip and payload==code:
				transmit(ip,SEND_PORT,"+"+ticket)


func back(ed) -> void:
	if state==REPLACE:
		state = PREVIEW
	elif state==PREVIEW:
		ed.cells = original
		original = []
		ed.note = "Dein eigener Bauplan ist unverändert."
		stop()
		state = CLOSED
	elif state==MENU:
		stop()
		state = CLOSED
	else:
		menu()


func row(i: int) -> Rect2:
	return Rect2(285,186+134*i,710,118)


func press(p: Vector2,ed) -> void:
	if state==PREVIEW:
		if STORE.has_point(p): state = REPLACE
		elif DISCARD.has_point(p) or (p.x<160 and p.y<78): back(ed)
		elif p.x>=1080 and p.y<78: ed.play()
		return
	if state==REPLACE:
		if DISCARD.has_point(p): back(ed)
		elif STORE.has_point(p):
			stop()
			var incoming = ed.cells
			ed.cells = original
			ed.remember()
			ed.cells = incoming
			original = []
			ed.save()
			ed.note = "Übernommen! Rückgängig holt deinen alten Bauplan zurück."
			state = CLOSED
		return
	if BACK.has_point(p):
		back(ed)
		return
	if state==MENU:
		if SEND.has_point(p) or COPY.has_point(p):
			message = ed.problem()
			if not message.is_empty(): return
			code = encode(ed.cells)
			if SEND.has_point(p): start(false)
			else:
				DisplayServer.clipboard_set(code)
				message = "Levelcode kopiert. Du kannst ihn jetzt in eine Nachricht einfügen."
		elif RECEIVE.has_point(p): start(true)
		elif PASTE.has_point(p): preview(DisplayServer.clipboard_get().strip_edges(),ed)
	elif state==FIND:
		var ids := nearby.keys()
		for i in ids.size():
			if row(i).has_point(p):
				ticket = ids[i]
				address = nearby[ticket].ip
				state = SENDING
				interval = 0
				timeout = 6
				return


func symbols(c,ed,id: String,center: Vector2) -> void:
	for i in 3:
		var k := 1+(id.substr(i*2,2).hex_to_int()%8)
		ed.icon(c,center+Vector2((i-1)*122,0),k,0.96)


func draw(c,ed) -> void:
	if state in [PREVIEW,REPLACE]:
		c.draw_rect(Rect2(0,579,1280,141),Art.INK)
		c.draw_rect(Rect2(0,0,1070,78),Art.INK)
		ed.label(c,Vector2(520,40),"Empfangen   ·   Vorschau",27,Art.GOLD,800)
		if state==REPLACE:
			c.draw_rect(Rect2(0,0,1280,580),Color(0,0,0,0.76))
			ed.label(c,Vector2(640,307),"Dein Level auf Platz %d ersetzen?" % (ed.slot+1),32,Color.WHITE,1120)
		ed.panel(c,DISCARD,"Abbrechen" if state==REPLACE else "Verwerfen")
		ed.panel(c,STORE,"Ja, ersetzen" if state==REPLACE else "Speichern",ed.RED if state==REPLACE else Art.MINT,Art.INK)
		return
	c.draw_rect(Rect2(0,0,1280,720),Color("#101e35"))
	ed.panel(c,BACK,"Zurück")
	ed.label(c,Vector2(640,60),"Level teilen   ·   Platz %d" % (ed.slot+1),32,Art.GOLD,800)
	var hint := "Beide Tablets ins gleiche WLAN bringen."
	if state==MENU:
		ed.panel(c,SEND,"")
		ed.panel(c,RECEIVE,"")
		for i in 2:
			var x := 400+480*i
			ed.label(c,Vector2(x,291),"↑" if i==0 else "↓",64,Art.GOLD if i==0 else Art.MINT)
			ed.label(c,Vector2(x,356),"Senden" if i==0 else "Empfangen",27)
		ed.panel(c,COPY,"Code kopieren")
		ed.panel(c,PASTE,"Code einfügen")
	elif state==LISTEN:
		hint = "Auf dem anderen Tablet bei Senden diese drei Bilder wählen."
		symbols(c,ed,ticket,Vector2(640,330))
	elif state==FIND:
		hint = "Tippe die Bilder an, die auf dem anderen Tablet zu sehen sind."
		if nearby.is_empty():
			ed.label(c,Vector2(640,330),"Warte auf Empfangen …",26,Art.MINT,900)
		var ids := nearby.keys()
		for i in ids.size():
			ed.panel(c,row(i),"")
			symbols(c,ed,ids[i],row(i).get_center())
	else:
		hint = "Level wird gesendet …"
		symbols(c,ed,ticket,Vector2(640,330))
	ed.label(c,Vector2(640,136),hint,25,Color.WHITE,1190)
	if state!=MENU: ed.label(c,Vector2(640,616),"%d s" % ceili(timeout),22)
	ed.label(c,Vector2(640,666),message,22,Art.GOLD,1220)
