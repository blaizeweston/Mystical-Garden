if (living) {
	float t = sample_time < 0. ? TIME : sample_time;
	float drift = .065*sin(UV.x*TAU + .9*UV.y) + .04*sin(UV.y*2.3);
	float wave = sap_wave(t, UV2.x + drift, frequency,beat_duration,speed,width);
	float furrow = .5+.5*sin(TAU*grain.x*4. + .68*sin(grain.y+TAU*grain.x)+grain.y*.72);
	float light = wave*(.46+.44*furrow+.22*grooves);
	EMISSION += intensity * (1.9*light*sap_color(tint.rgb,.48*wave*furrow)
		+ .44*wave*wave*furrow*furrow*vec3(1.,.40,.073));
}
