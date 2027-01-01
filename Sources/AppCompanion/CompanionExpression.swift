public enum CompanionExpression: String, CaseIterable, Sendable {
    case calm, listening, thinking, speaking, curious, surprised
    case happy, proud, loving, sad, unimpressed, sleepy
    case focused, hesitant, idea, excited, cheering, relieved
    case shy, giggling, tongueOut, embarrassed, puffed, dizzy
    case smirk, wink, skeptical, plotting, nailedIt, swagger
    case whoMe, innocent, peeking, whistling, offline, sneaking

    // A complete expression for widgets and reduced motion, even when its animation starts neutral.
    var stillPose: CompanionPose {
        switch self {
        case .calm:
            .init()
        case .listening:
            .init(
                y: -1, size: 1.055, roll: -6, lookX: -2, lookY: -2, dist: 79, wide: 21, high: 37,
                lip: 24, smile: 12
            )
        case .thinking:
            .init(
                roll: -8, lookX: 14, lookY: -11, high: 30, brow: 0.94, browLean: 5, browArc: 6,
                raise: 7, lip: 13, smile: -2, mx: 11, my: 38, cant: -8, dots: 1
            )
        case .speaking:
            .init(roll: 2, dist: 75, high: 33, lip: 24, smile: 8, opening: 18)
        case .curious:
            .init(
                roll: 13, lookX: 4, flat: 0.14, l: 1.1, r: 0.65, brow: 1, browLean: -4, browArc: 8,
                raise: -13, lip: 15, smile: -2, opening: 6, mx: -6, cant: 9
            )
        case .surprised:
            .init(
                y: -5, size: 1.04, lookY: -1, dist: 83, wide: 30, high: 41, brow: 0.96, browLift: 6,
                browArc: 10, lip: 15, smile: -13, opening: 31, my: 51
            )
        case .happy:
            .init(
                y: -3, wide: 25, high: 30, ap: 0, bend: 26, lip: 39, smile: 10, opening: 26, my: 30,
                blush: 0.86, sparks: 1
            )
        case .proud:
            .init(
                roll: -7, lookX: 8, high: 29, flat: 0.62, l: 0.38, r: 0.88, slip: 4, brow: 0.9,
                browArc: 4, raise: 10, smile: 13, mx: 8, my: 35, cant: -17
            )
        case .loving:
            .init(
                size: 1.065, roll: 4, wide: 26, high: 29, lip: 22, smile: 13, opening: 5, my: 37,
                blush: 1, hearts: 1
            )
        case .sad:
            .init(
                y: 5, lookY: 3, wide: 23, high: 30, ap: 0.95, flat: 0.15, brow: 1, browLean: 22,
                lip: 21, smile: -10, my: 51, tremble: 1.4, blush: 0.37, tear: 1
            )
        case .unimpressed:
            .init(
                y: 6, lookX: -10, wide: 22, high: 26, ap: 0.5, flat: 1, brow: 0.68, browLift: -8,
                browArc: 0, raise: 1.4, lip: 25, smile: 0, my: 39
            )
        case .sleepy:
            .init(y: 9, size: 0.96, roll: 9, high: 28, ap: 0, bend: -13, lip: 14, smile: 5, my: 38)
        case .focused:
            .init(
                size: 1.045, dist: 66, wide: 17, high: 31, ap: 0.88, tilt: -5, flat: 0.28, brow: 1,
                browLift: -7, browLean: -11, browArc: 2, lip: 19, smile: 3.6, my: 36
            )
        case .hesitant:
            .init(
                roll: -4, lookX: -13, high: 29, l: 0.7, brow: 0.91, browLean: 11, raise: 7, lip: 22,
                smile: 1, mx: 11, my: 40, cant: 11, wave: 4
            )
        case .idea:
            .init(
                wide: 22, high: 36, ap: 1.03, brow: 0.83, browLift: 3, browArc: 9, lip: 31, smile: 5,
                opening: 20, my: 39, rays: 1
            )
        case .excited:
            .init(
                size: 1.03, lookY: -3, dist: 78, wide: 23, high: 32, lip: 20, smile: 10, opening: 4,
                my: 38, blush: 0.6, stars: 1
            )
        case .cheering:
            .init(
                y: 2, roll: -4, brow: 0.93, browLift: -8, browLean: -22, browArc: 1, lip: 35, smile: 3,
                opening: 28, my: 27, squeeze: 1
            )
        case .relieved:
            .init(
                y: 2, roll: 3, ap: 0, bend: -11, brow: 0.42, browLean: 10, lip: 13, smile: -6,
                opening: 14, mx: 7, my: 41, wind: 1
            )
        case .shy:
            .init(
                y: 6, size: 0.94, roll: 10, lookX: 11, lookY: 6, ap: 0.38, bend: -6, flat: 0.4, lip: 18,
                smile: 9, mx: -4, my: 44, cant: 5, blush: 1
            )
        case .giggling:
            .init(
                wide: 23, ap: 0, bend: 18, brow: 0.55, browLift: -16, browLean: 11, lip: 23, smile: 9,
                my: 36, blush: 0.82, wave: 5
            )
        case .tongueOut:
            .init(
                roll: -9, wide: 23, high: 33, bend: 1, r: 0, lip: 35, smile: 11, opening: 9, my: 30,
                blush: 0.69, tongue: 1
            )
        case .embarrassed:
            .init(
                lookX: -11, ap: 0.68, bend: 3, flat: 0.28, brow: 0.97, browLean: 17, browArc: 3,
                raise: 2, lip: 27, smile: 10, my: 39, cant: -6, sweat: 1
            )
        case .puffed:
            .init(
                dist: 69, wide: 20, high: 28, tilt: -16, flat: 0.43, brow: 1, browLift: -4,
                browLean: -31, browArc: 2, lip: 17, smile: -12, my: 46, blush: 0.74, puff: 1
            )
        case .dizzy:
            .init(roll: 7, lookY: -3, dist: 78, lip: 27, smile: -2, my: 39, spiral: 1, wave: 7)
        case .smirk:
            .init(
                roll: -5, lookX: 12, wide: 25, high: 29, ap: 0.69, flat: 0.91, l: 0.7, brow: 1,
                browLift: -7, browLean: -6, raise: 11, lip: 34, smile: 10, mx: 6, my: 39, cant: -5,
                hook: 16, iris: 0.9
            )
        case .wink:
            .init(
                roll: 5, wide: 21, high: 29, r: 0, brow: 1, browArc: 11, raise: -8, mx: -4, cant: 9,
                blush: 0.48, hook: -13, glint: 0.75, arch: 21
            )
        case .skeptical:
            .init(
                roll: -4, lookX: -10, wide: 28, high: 28, flat: 0.76, r: 0.47, brow: 1, browLift: -3,
                browLean: 3, browArc: 3, raise: -15, lip: 21, smile: -3, mx: 5, cant: 9, iris: 1
            )
        case .plotting:
            .init(
                dist: 68, wide: 29, high: 33, ap: 0.64, tilt: -19, flat: 0.82, brow: 0.94,
                browLift: -10, browLean: -23, browArc: 1, lip: 38, my: 28, fang: 1
            )
        case .nailedIt:
            .init(
                ap: 0, bend: 15, tilt: 2, brow: 0.78, browLift: -8, browLean: -6, lip: 43, smile: 6,
                opening: 20, my: 29, cant: -5, teeth: 1, glint: 1
            )
        case .swagger:
            .init(
                roll: 8, ap: 0.6, flat: 0.83, lip: 26, smile: 9, mx: -4, my: 36, cant: 10, hook: -14,
                glint: 0.8, shades: 1
            )
        case .whoMe:
            .init(
                roll: 7, lookX: 10, dist: 77, wide: 28, high: 28, brow: 1, browLean: 8, browArc: 11,
                lip: 16, smile: -6, opening: 17, iris: 0.95
            )
        case .innocent:
            .init(
                roll: -6, dist: 72, wide: 32, high: 37, brow: 0.93, browLean: 17, browArc: 3, lip: 22,
                smile: 12, my: 40, blush: 0.82, doe: 1, cat: 1
            )
        case .peeking:
            .init(
                lookX: 11, wide: 25, high: 33, bend: -9, l: 0, r: 0.38, slip: -2, brow: 0.7, raise: 9,
                lip: 20, smile: 4, my: 44, hook: 12
            )
        case .whistling:
            .init(
                roll: -7, lookX: -12, lookY: -13, wide: 23, high: 30, brow: 0.44, browLift: -4,
                browArc: 6, lip: 15, smile: 0, mx: 9, my: 38, iris: 0.84, whistle: 1, note: 1
            )
        case .offline:
            .init(roll: 11, slip: 6, lip: 22, smile: 0, my: 36, dots: 1, offline: 1)
        case .sneaking:
            .init(
                x: 12, roll: 10, lookX: 16, wide: 24, high: 29, ap: 0.73, lip: 20, smile: 7, mx: -12,
                my: 39, cant: 10, hook: -9, iris: 1, dash: 1
            )
        }
    }
}

public enum CompanionIntensity: String, CaseIterable, Sendable {
    case subtle, natural, exaggerated

    var gain: Double {
        switch self {
        case .subtle: 0.5
        case .natural: 1
        case .exaggerated: 1.38
        }
    }
}

/// Read-only expression values for synchronizing custom artwork with the face.
/// Angles use degrees, offsets use drawing units and effect weights interpolate between poses.
public struct CompanionPose: Equatable, Sendable {
    // The sticker and face have separate local coordinates. All angles are in degrees.
    var x: Double = 0
    public internal(set) var y: Double = 0
    var size: Double = 1
    public internal(set) var roll: Double = 0
    public internal(set) var lookX: Double = 0
    public internal(set) var lookY: Double = 0
    public internal(set) var squash: Double = 0

    var dist: Double = 76
    var wide: Double = 19
    var high: Double = 34
    var ap: Double = 1
    var bend: Double = 0
    var tilt: Double = 0
    var flat: Double = 0
    var l: Double = 1
    var r: Double = 1
    var slip: Double = 0

    public internal(set) var brow: Double = 0
    var browLift: Double = 0
    var browLean: Double = 0
    var browArc: Double = 5
    var raise: Double = 0

    var lip: Double = 28
    var smile: Double = 14
    var opening: Double = 0
    public var mouthX: Double { mx }
    var mx: Double = 0
    var my: Double = 43
    var cant: Double = 0
    var tremble: Double = 0

    var blush: Double = 0
    public internal(set) var hearts: Double = 0
    var tear: Double = 0
    public internal(set) var sparks: Double = 0
    var dots: Double = 0
    var shake: Double = 0

    public internal(set) var stars: Double = 0
    var spiral: Double = 0
    var squeeze: Double = 0
    public internal(set) var rays: Double = 0
    var wind: Double = 0
    public internal(set) var puff: Double = 0
    public internal(set) var tongue: Double = 0
    var sweat: Double = 0
    var wave: Double = 0

    var hook: Double = 0
    public internal(set) var fang: Double = 0
    var teeth: Double = 0
    var glint: Double = 0
    public internal(set) var shades: Double = 0
    var iris: Double = 0
    public internal(set) var doe: Double = 0
    public internal(set) var cat: Double = 0
    public internal(set) var whistle: Double = 0
    var note: Double = 0
    var offline: Double = 0
    public internal(set) var dash: Double = 0
    var arch: Double = 0

    var blinkLeft: Double = 0
    var blinkRight: Double = 0

    func interpolated(to: CompanionPose, fraction: Double) -> CompanionPose {
        guard fraction > 0 else { return self }
        guard fraction < 1 else { return to }
        func mix(_ a: Double, _ b: Double) -> Double { a + (b - a) * fraction }

        return CompanionPose(
            x: mix(x, to.x), y: mix(y, to.y), size: mix(size, to.size), roll: mix(roll, to.roll),
            lookX: mix(lookX, to.lookX), lookY: mix(lookY, to.lookY), squash: mix(squash, to.squash),
            dist: mix(dist, to.dist), wide: mix(wide, to.wide), high: mix(high, to.high), ap: mix(ap, to.ap),
            bend: mix(bend, to.bend), tilt: mix(tilt, to.tilt), flat: mix(flat, to.flat), l: mix(l, to.l),
            r: mix(r, to.r), slip: mix(slip, to.slip), brow: mix(brow, to.brow),
            browLift: mix(browLift, to.browLift), browLean: mix(browLean, to.browLean),
            browArc: mix(browArc, to.browArc), raise: mix(raise, to.raise), lip: mix(lip, to.lip),
            smile: mix(smile, to.smile), opening: mix(opening, to.opening), mx: mix(mx, to.mx),
            my: mix(my, to.my), cant: mix(cant, to.cant), tremble: mix(tremble, to.tremble),
            blush: mix(blush, to.blush), hearts: mix(hearts, to.hearts), tear: mix(tear, to.tear),
            sparks: mix(sparks, to.sparks), dots: mix(dots, to.dots), shake: mix(shake, to.shake),
            stars: mix(stars, to.stars), spiral: mix(spiral, to.spiral), squeeze: mix(squeeze, to.squeeze),
            rays: mix(rays, to.rays), wind: mix(wind, to.wind), puff: mix(puff, to.puff),
            tongue: mix(tongue, to.tongue), sweat: mix(sweat, to.sweat), wave: mix(wave, to.wave),
            hook: mix(hook, to.hook), fang: mix(fang, to.fang), teeth: mix(teeth, to.teeth),
            glint: mix(glint, to.glint), shades: mix(shades, to.shades), iris: mix(iris, to.iris),
            doe: mix(doe, to.doe), cat: mix(cat, to.cat), whistle: mix(whistle, to.whistle),
            note: mix(note, to.note), offline: mix(offline, to.offline), dash: mix(dash, to.dash),
            arch: mix(arch, to.arch), blinkLeft: mix(blinkLeft, to.blinkLeft),
            blinkRight: mix(blinkRight, to.blinkRight)
        )
    }
}
