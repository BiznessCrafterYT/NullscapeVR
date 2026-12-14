extends RefCounted

# Rows use the VR IDs (Weight Band is the stackable movement ring).
# Each pair is [standard, Extreme], indexed by the number already owned.
const ROWS := {
	&"weight_band": [[80,80,80,1000], [80,80,80,1250]],
	&"radar": [[125], [150]],
	&"radar_tripmines": [[300], [400]],
	&"radar_altars": [[250], [300]],
	&"altar_boons": [[525,1750], [600,2250]],
	&"star_marts": [[400], [500]],
	&"helmet": [[325], [375]],
	&"advanced_gravity_coil": [[600], [650]],
	&"birthday_pony": [[300], [400]],
	&"barrier": [[500,1250,2750], [500,1500,3250]],
	&"larger_grapple_points": [[300], [325]],
	&"propeller_hat": [[650], [750]],
	&"radar_instruments": [[750], [900]],
	&"shark_tail": [[1000], [1200]],
	&"shadow_cloak": [[1850], [2250]],
	&"gift_magnet": [[1250,1750,2250,5000], [1500,2100,2700,6000]],
	&"matrix_tetrahedron": [[2000], [2750]],
	&"fleeting_fate": [[2250], [2750]],
	&"panic_necklace": [[2250], [2750]],
	&"aggro_magnet": [[2500], [3000]],
	&"debuff_magnet": [[2500], [3000]],
	&"gih_idol": [[3000,6000,9000,12000,15000,22500], [4000,7000,10000,13000,16000,25000]],
	&"drowned_aegis": [[5499], [6000]],
	&"jet_boosters": [[6000], [7000]],
	&"magnified_levels": [[2000,5000,12500,17500], [3000,9000,15000,20000]],
	&"quixotic_wing": [[30000], [35000]],
	&"transient_pennon": [[30000], [35000]],
}
