extends RefCounted

const BANK = preload("res://assets/characters/motion_data.gd")
# Joint order: hip, left knee/ankle/toe, right knee/ankle/toe, neck,
# left shoulder/elbow/wrist, right shoulder/elbow/wrist.
var phase := 0.0
var weight := 0.0
var run := 0.0
var push_phase := 0.0
var jump_time := 0.0

func advance(dt, distance, speed, pushing, flying):
	if pushing:
		push_phase = fposmod(push_phase+distance/100.0,1)
	elif not flying:
		run = move_toward(run,smoothstep(150,310,absf(speed)),dt*6)
		phase = fposmod(phase+distance/lerpf(85,198,run),1)
	weight = move_toward(weight,1 if distance>.05 and not pushing else 0,dt*8)
	jump_time = jump_time+dt if flying else 0.0

func sample_clip(clip, t):
	var frames = BANK.CLIPS[clip]
	var u = clampf(t,0,1)*(frames.size()-1)
	var i = mini(int(u),frames.size()-2)
	var pose = PackedVector2Array()
	for j in range(0,28,2):
		var a = frames[i]
		var b = frames[i+1]
		pose.append(Vector2(lerpf(a[j],b[j],u-i),-lerpf(a[j+1],b[j+1],u-i)))
	var root = pose[0].x
	for k in pose.size():
		pose[k].x -= root
		pose[k].y *= .82
	return pose

func blend(a,b,w):
	for i in a.size():
		a[i] = a[i].lerp(b[i],w)
	return a

func pose(clock, effort, windup, landing, altitude, lift):
	var idle = sample_clip("Idle_Loop",fmod(clock/2.5,1))
	# Bring the wide 3D stance closer to the side-profile reference.
	for joint in [1,2,3,4,5,6]:
		idle[joint].x += -14 if joint<4 else 12
	var walk = sample_clip("Walk_Loop",phase)
	var jog = sample_clip("Jog_Fwd_Loop",phase)
	for joint in range(1,7):
		jog[joint].x *= .74
		jog[joint].y = jog[0].y+(jog[joint].y-jog[0].y)*1.05
	var p = blend(idle,blend(walk,jog,run),weight)
	if windup>0:
		return blend(p,sample_clip("Jump_Start",0),1-windup/.075)
	if altitude>0:
		var up = sample_clip("Jump_Start",minf(jump_time*.95,1))
		var air = blend(up,sample_clip("Jump_Loop",jump_time),smoothstep(.22,.5,jump_time))
		return blend(air,sample_clip("Jump_Land",0),smoothstep(260,800,-lift))
	if landing>0:
		var u = 1-landing/.32
		return blend(sample_clip("Jump_Land",u*.72),p,smoothstep(.35,1,u))
	if effort>0:
		var shove = sample_clip("Push_Loop",push_phase)
		shove[0].y -= 8
		# One planted foot and one swinging foot. Translate a planted toe
		# backwards by precisely the distance the crate advanced.
		for leg in [1,4]:
			var t = fposmod(push_phase+(.14 if leg==1 else .64),1)
			var swing = clampf((t-.54)/.46,0,1)
			var toe = Vector2(28-100*t+100*smoothstep(0,1,swing),-4-11*sin(swing*PI))
			var ankle = toe+Vector2(-14,-6-6*sin(swing*PI))
			var delta = ankle-shove[0]
			var bend = sqrt(maxf(0,37*37-delta.length_squared()*.25))
			var knee = shove[0].lerp(ankle,.5)+delta.orthogonal().normalized()*bend
			shove[leg] = knee.lerp(shove[leg],.22)
			shove[leg+1] = ankle
			shove[leg+2] = toe
		p = blend(p,shove,smoothstep(0,1,effort))
	return p

func slide_pose(joints:PackedVector2Array, weight:float, remaining:float):
	var recover = 1.-smoothstep(.08,.34,remaining)
	var hip = Vector2(0,-16-29*recover)
	joints[0] = joints[0].lerp(hip,weight)
	for leg in [1,4]:
		var reach = 72. if leg == 1 else 32.
		var ankle = Vector2(lerpf(reach,18 if leg == 1 else -17,recover),-8)
		var delta = ankle-hip
		var bend = sqrt(maxf(0,37*37-delta.length_squared()*.25))
		var knee = hip.lerp(ankle,.5)+delta.normalized().orthogonal()*bend
		var toe = ankle+Vector2(16,lerpf(-9,4,recover) if leg == 1 else 4)
		joints[leg] = joints[leg].lerp(knee,weight)
		joints[leg+1] = joints[leg+1].lerp(ankle,weight)
		joints[leg+2] = joints[leg+2].lerp(toe,weight)
