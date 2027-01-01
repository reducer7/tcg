// The cursed card's visitors: solid arms which rise out of the card towards the
// viewer, ray marched. Positions are in card heights: x and y across the card,
// z up from its face.
//
// Points along the arms are worked out as they are needed, never kept in arrays,
// which some drivers are very slow to index.

const int ARMS = 4;
const int PIECES = 10;
// The furthest an arm sways from its curve.
const float SWAY_REACH = 0.045;
// The furthest a tip is drawn towards the mouse.
const float LURE_REACH = 0.2;

// Where the mouse is, in x and y from the card's centre, and in z how strongly
// the arms are drawn to it.
uniform vec3 lure = vec3(0.0);

// A Bezier curve from its root on the card to its tip, and how thick the root is.
struct Arm {
	vec3 a;
	vec3 b;
	vec3 c;
	vec3 d;
	float width;
};

Arm shape_of(int i) {
	if (i == 0) {
		return Arm(vec3(0.24, 0.27, -0.01), vec3(0.44, 0.24, 0.26), vec3(0.42, -0.12, 0.4), vec3(0.17, -0.05, 0.31), 0.06);
	} else if (i == 1) {
		return Arm(vec3(-0.23, -0.16, -0.01), vec3(-0.38, -0.2, 0.2), vec3(-0.4, -0.44, 0.28), vec3(-0.17, -0.4, 0.22), 0.042);
	} else if (i == 2) {
		return Arm(vec3(0.23, -0.31, -0.01), vec3(0.24, -0.34, 0.24), vec3(0.45, -0.52, 0.24), vec3(0.35, -0.24, 0.24), 0.038);
	}
	return Arm(vec3(0.02, 0.44, -0.01), vec3(-0.01, 0.52, 0.22), vec3(0.22, 0.58, 0.28), vec3(0.24, 0.38, 0.22), 0.044);
}

// An arm's shape, bent towards the mouse. The root stays where it is.
Arm arm_of(int i) {
	Arm arm = shape_of(i);
	// Kept where the tips can't be cut off by the edge of what is drawn.
	vec2 to = clamp(lure.xy, vec2(-0.4, -0.55), vec2(0.4, 0.55)) - arm.d.xy;
	vec2 pull = to * min(1.0, LURE_REACH / max(length(to), 0.0001)) * lure.z;
	arm.b.xy += pull * 0.15;
	arm.c.xy += pull * 0.6;
	arm.d.xy += pull;
	return arm;
}

vec3 arm_point(Arm arm, float t) {
	float u = 1.0 - t;
	return arm.a * (u * u * u) + arm.b * (3.0 * u * u * t) + arm.c * (3.0 * u * t * t) + arm.d * (t * t * t);
}

// How far an arm has writhed at a height above the card; more, higher up.
vec3 sway(float z, float seed) {
	float phase = TIME * 1.5 + seed - z * 14.0;
	return vec3(sin(phase), cos(phase * 0.8 + 1.0), 0.0) * min(z * z * 0.3, 0.03);
}

float arm_radius(float t, float width) {
	return width * pow(max(1.0 - t, 0.0), 0.85) + 0.005;
}

// Distance to the smooth arm between two of its pieces, and how far along the
// whole arm the nearest part is.
vec2 arm_core(vec3 p, Arm arm, int first, int last) {
	vec2 nearest = vec2(1000.0, 0.0);
	vec3 from = arm_point(arm, float(first) / float(PIECES));
	for (int i = first; i < last; i++) {
		vec3 to = arm_point(arm, float(i + 1) / float(PIECES));
		vec3 pa = p - from;
		vec3 ba = to - from;
		float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
		float t = (float(i) + h) / float(PIECES);
		float d = length(pa - ba * h) - arm_radius(t, arm.width);
		if (d < nearest.x) {
			nearest = vec2(d, t);
		}
		from = to;
	}
	return nearest;
}

// The two rows of suckers. Returns the raised rim and the hollow inside it.
vec2 arm_suckers(vec3 p, Arm arm, float t) {
	float u = 1.0 - t;
	vec3 along = normalize((arm.b - arm.a) * (u * u) + (arm.c - arm.b) * (2.0 * u * t) + (arm.d - arm.c) * (t * t));
	vec3 out_from = normalize(p - arm_point(arm, t));
	// The underside is turned up and in, where the viewer can see it.
	vec3 toward = vec3(-normalize(arm.a.xy) * 0.7, 1.0);
	vec3 under = normalize(toward - along * dot(toward, along));
	float angle = atan(dot(out_from, cross(along, under)), dot(out_from, under));
	// Spacing shrinks with the arm.
	float count = -log(arm_radius(t, arm.width)) * 0.42 / arm.width;
	float q = length(vec2(fract(count) - 0.5, (abs(angle) - 0.58) * 0.85));
	float fade = 1.0 - smoothstep(0.82, 0.94, t);
	float hollow = (1.0 - smoothstep(0.12, 0.2, q)) * fade;
	float rim = (1.0 - smoothstep(0.34, 0.43, q)) * fade - hollow;
	return vec2(rim, hollow);
}

float arm_distance(vec3 p, Arm arm, int first, int last) {
	vec3 still = p - sway(p.z, arm.width * 90.0);
	vec2 core = arm_core(still, arm, first, last);
	float d = core.x;
	if (d < 0.012) {
		d -= arm_suckers(still, arm, core.y).x * arm_radius(core.y, arm.width) * 0.2;
	}
	// Nothing shows below the face of the card.
	return max(d, -p.z);
}

vec3 arm_shade(vec3 p, vec3 view, Arm arm, int first, int last, float cursed_twice) {
	const vec2 e = vec2(1.0, -1.0) * 0.0015;
	vec3 normal = normalize(e.xyy * arm_distance(p + e.xyy, arm, first, last)
			+ e.yyx * arm_distance(p + e.yyx, arm, first, last)
			+ e.yxy * arm_distance(p + e.yxy, arm, first, last)
			+ e.xxx * arm_distance(p + e.xxx, arm, first, last));
	vec3 still = p - sway(p.z, arm.width * 90.0);
	vec2 sucker = arm_suckers(still, arm, arm_core(still, arm, first, last).y);

	vec3 light = normalize(vec3(-0.55, -0.6, 0.6));
	float diffuse = max(dot(normal, light), 0.0);
	vec3 color = mix(vec3(0.014, 0.001, 0.025), vec3(0.17, 0.035, 0.26), diffuse);
	// Mottled hide.
	color *= 0.85 + 0.15 * sin(still.x * 140.0 + sin(still.y * 90.0)) * sin(still.y * 120.0 + still.z * 100.0);
	color = mix(color, vec3(0.5, 0.2, 0.56) * (0.45 + 0.65 * diffuse), sucker.x);
	color = mix(color, vec3(0.07, 0.005, 0.1), sucker.y);

	float rim = pow(1.0 - max(dot(normal, view), 0.0), 2.5);
	color += mix(vec3(0.42, 0.1, 0.62), vec3(0.7, 0.05, 0.28), cursed_twice) * rim * 0.8;
	float shine = pow(max(dot(normal, normalize(light + view)), 0.0), 40.0);
	color += vec3(0.65, 0.48, 0.85) * shine * 0.7;
	// Dim where it leaves the dark.
	return color * mix(0.25, 1.0, smoothstep(0.0, 0.16, p.z));
}

// Casts a ray at the arms. Returns the colour and cover of the nearest, and how
// high above the card that is.
vec4 cast_arms(vec3 eye, vec3 ray, float pixel, float cursed_twice, out float height) {
	vec4 result = vec4(0.0);
	float nearest = 1000.0;
	height = 0.0;
	for (int i = 0; i < ARMS; i++) {
		Arm arm = arm_of(i);
		// Find the stretch of the arm the ray passes close to, and march only that.
		int first = PIECES;
		int last = 0;
		float travel = 1000.0;
		float leave = 0.0;
		vec3 from = arm.a;
		for (int piece = 0; piece < PIECES; piece++) {
			vec3 to = arm_point(arm, float(piece + 1) / float(PIECES));
			vec3 middle = (from + to) * 0.5;
			float bound = distance(from, middle) + SWAY_REACH + pixel
					+ arm_radius(float(piece) / float(PIECES), arm.width) * 1.2;
			from = to;
			float closest = dot(middle - eye, ray);
			vec3 miss = eye + ray * closest - middle;
			float reach = bound * bound - dot(miss, miss);
			if (reach > 0.0) {
				first = min(first, piece);
				last = piece + 1;
				travel = min(travel, closest - sqrt(reach));
				leave = max(leave, closest + sqrt(reach));
			}
		}
		if (first >= last) {
			continue;
		}
		float graze = 1000.0;
		float graze_at = travel;
		for (int step_count = 0; step_count < 32 && travel < leave; step_count++) {
			float d = arm_distance(eye + ray * travel, arm, first, last);
			if (d < graze) {
				graze = d;
				graze_at = travel;
			}
			if (d < pixel * 0.3) {
				break;
			}
			travel += max(d * 0.8, pixel * 0.5);
		}
		// Part cover for rays which only graze the edge, to smooth it.
		float cover = 1.0 - smoothstep(0.0, pixel, graze);
		if (cover <= 0.0) {
			continue;
		}
		vec3 hit = eye + ray * graze_at;
		// Arms emerge from the card rather than sitting on it.
		cover *= smoothstep(0.0, 0.045, hit.z);
		vec4 here = vec4(arm_shade(hit, -ray, arm, first, last, cursed_twice), cover);
		if (graze_at < nearest) {
			here.rgb = mix(result.rgb, here.rgb, max(here.a, 1.0 - result.a));
			result = vec4(here.rgb, here.a + result.a * (1.0 - here.a));
			nearest = graze_at;
			height = hit.z;
		} else {
			result.rgb = mix(here.rgb, result.rgb, max(result.a, 1.0 - here.a));
			result.a += here.a * (1.0 - result.a);
		}
	}
	return result;
}

// What the arms do to the card below: their shadows, and the dark rifts which
// they climb out of, with a faint glowing lip.
vec3 arm_marks(vec2 p) {
	float shadow = 0.0;
	float rift = 0.0;
	float lip = 0.0;
	for (int i = 0; i < ARMS; i++) {
		Arm arm = arm_of(i);
		// Lit from above and to the left, so the shadow falls down and right.
		vec2 from = arm.a.xy;
		float from_height = arm.a.z;
		for (int piece = 0; piece < PIECES; piece++) {
			vec3 point = arm_point(arm, float(piece + 1) / float(PIECES));
			vec2 to = (point + sway(point.z, arm.width * 90.0)).xy + point.z * vec2(0.3, 0.38);
			vec2 ab = to - from;
			float h = clamp(dot(p - from, ab) / max(dot(ab, ab), 0.00001), 0.0, 1.0);
			float radius = arm_radius((float(piece) + h) / float(PIECES), arm.width);
			float soft = 0.008 + mix(from_height, point.z, h) * 0.1;
			float d = length(p - from - ab * h);
			shadow = max(shadow, 1.0 - smoothstep(radius - soft, radius + soft, d));
			from = to;
			from_height = point.z;
		}
		vec2 from_root = p - arm.a.xy;
		float r = length(from_root) / arm.width
				+ sin(atan(from_root.y, from_root.x) * 5.0 + TIME * 0.7 + float(i)) * 0.16;
		rift = max(rift, 1.0 - smoothstep(1.0, 2.3, r));
		lip = max(lip, exp(-pow((r - 1.75) * 3.5, 2.0)));
	}
	return vec3(shadow, rift, lip);
}
