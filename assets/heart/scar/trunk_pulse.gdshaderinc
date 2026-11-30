// Carry the same pulse into the sculpted buttresses before the routes emerge.
float radial=length(p.xz);
float bearing=atan(p.x,p.z+.0001);
float basal=(1.-smoothstep(.24,.89,p.y/core_span))*smoothstep(.32,.92,radial);
float drift=.10*sin(bearing*3.+radial)+.09*sin(bearing*5.-radial*.53);
float flow=sap_wave(sample_time<0.?TIME:sample_time,radial+drift,frequency,duration,flow_speed,flow_width);
EMISSION += visibility*flow_intensity*flow*basal*(.36+.81*crease)*vec3(.97,.24,.043);
