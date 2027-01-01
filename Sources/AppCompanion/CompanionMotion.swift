import Foundation

extension CompanionPose {
    static func reaction(
        _ expression: CompanionExpression, at time: TimeInterval, intensity: CompanionIntensity = .exaggerated
    ) -> Self {
        let settle = 0.25
        let start = CompanionSticker.reactionDuration - settle
        guard time > start else {
            return sample(expression, time: time, intensity: intensity)
        }

        // Keep a hint of the mood, but release held winks, props and open mouths.
        // The calm motion shares the original clock so breathing stays in phase.
        let mood = expression.stillPose
        var idle = Self(roll: mood.roll * 0.4, brow: mood.brow * 0.6, browLean: mood.browLean * 0.5,
                        smile: mood.smile, blush: mood.blush * 0.6)
        idle.animate(.calm, at: time)
        guard time < CompanionSticker.reactionDuration else { return idle }
        let action = sample(expression, time: time, intensity: intensity)
        return action.interpolated(to: idle, fraction: smooth((time - start) / settle))
    }

    /// Time is elapsed seconds since the expression began. A nil clock requests the still artwork.
    static func sample(
        _ expression: CompanionExpression,
        time: Double?,
        intensity: CompanionIntensity
    ) -> CompanionPose {
        var pose = expression.stillPose
        if let time {
            pose.animate(expression, at: max(0, time))
        }
        pose.apply(intensity)
        return pose
    }

    private mutating func apply(_ intensity: CompanionIntensity) {
        let gain = intensity.gain
        let neutral = CompanionPose()
        roll *= gain
        lip = neutral.lip + (lip - neutral.lip) * gain
        y *= gain
        x *= gain
        mx *= gain
        cant *= gain
        smile = neutral.smile + (smile - neutral.smile) * gain
        raise *= gain
        browLean *= gain
        squash *= gain
        tilt *= gain
        tremble *= gain
        size = min(1.155, max(0.84, 1 + (size - 1) * gain))
        hook *= 0.4 + 0.6 * gain
        brow *= min(1, gain + 0.25)
        blush *= gain
        switch intensity {
        case .subtle:
            opening *= 0.57
            lookY *= 0.8
            sparks = 0
            dots = 0
        case .natural:
            opening *= 0.875
            lookY *= 0.965
        case .exaggerated:
            opening *= 1.18
            lookY *= 1.13
        }
    }

    private mutating func animate(_ expression: CompanionExpression, at t: Double) {
        let cycle = t.truncatingRemainder(dividingBy: 5.7)
        let rest = sin(t * 1.93)
        let enter = peak(t, 0.18, 0.15)
        let u = t.truncatingRemainder(dividingBy: 4.2)
        func beat(_ center: Double, _ width: Double) -> Double {
            // Wrap the lead-in of early beats across the end of the loop.
            let distance = abs(u - center)
            return peak(min(distance, 4.2 - distance), 0, width)
        }
        func hold(_ start: Double, _ end: Double, _ rise: Double = 0.18) -> Double {
            smooth((u - start) / rise) - smooth((u - end) / rise)
        }

        switch expression {
        case .calm:
            let glance = smooth((cycle - 2.3) / 0.16) - smooth((cycle - 3.32) / 0.2)
            lookX += glance * 9
            lookY -= glance * 4
            roll += 2 * glance
            smile += enter * 6
        case .listening:
            let listen = t.truncatingRemainder(dividingBy: 3.65)
            let nod = peak(listen, 0.88, 0.14) + 0.57 * peak(listen, 1.22, 0.12)
            roll += 1.5 * sin(t * 1.68) - enter * 3
            size += enter * 0.045
            y += nod * 6
            lookY += nod * 4
            squash += 0.023 * nod
            brow = 0.59 * enter
        case .thinking:
            let think = t.truncatingRemainder(dividingBy: 4.15)
            let side = smooth((think - 1.65) / 0.19) - smooth((think - 3.3) / 0.19)
            lookX -= side * 26
            roll += side * 8
            raise -= side * 10
            mx -= side * 20
            cant += side * 14
            browLift += 3 * enter
            smile += rest * 1.4
        case .speaking:
            speak(at: t)
        case .curious:
            roll += 4 * enter + rest * 1.6
            raise -= 4 * peak(t, 0.4, 0.25)
            lookX += 5 * enter
            opening += enter * 4
        case .surprised:
            let recoil = peak(t, 0.14, 0.12)
            let settle = smooth((t - 0.85) / 0.45)
            size += 0.075 * recoil
            y -= 9 * recoil
            browLift += 4 * recoil
            opening += 5 * recoil - 9 * settle
            lip -= 4 * settle
            smile += 4 * settle
        case .happy:
            let joy = t.remainder(dividingBy: 3.9)
            let jump = peak(joy, 0.36, 0.15) + 0.48 * peak(joy, 0.72, 0.13)
            y += 5 * peak(joy, 0.1, 0.075) - 14 * jump
            squash += 0.052 * (peak(joy, 0.12, 0.1) - jump)
            roll = -5 * jump + sin(t * 3) * 1.8
            opening += 6 * jump + 2.4 * sin(t * 4)
            sparks = 0.33 + 0.66 * peak(joy, 0.56, 0.58)
        case .proud:
            raise += 6 * peak(t, 0.5, 0.18)
            lookX += 5 * peak(t, 0.45, 0.22)
            l *= 1 - peak(t, 0.63, 0.105)
            cant -= peak(t, 0.7, 0.28) * 4
        case .loving:
            size += 0.037 * (peak(t, 0.25, 0.1) + peak(t, 0.55, 0.12))
            roll += 3 * sin(t * 2.75)
            y += 2.5 * sin(t * 3)
        case .sad:
            mx += 1.3 * sin(19 * t)
            lookY += 3 * rest
            tremble += 0.65 * sin(13 * t)
            raise = 1.4 * sin(t * 3)
        case .unimpressed:
            lookX += 10 * smooth((t - 0.5) / 0.24)
            y += 3 * smooth((t - 0.48) / 0.34)
            raise += 6 * peak(t, 0.81, 0.31)
        case .sleepy:
            let yawn = peak(cycle, 1.82, 0.52)
            roll += 3 * sin(t * 1.72) - yawn * 8
            opening += yawn * 32
            my += yawn * 5
            smile -= yawn * 19
            y += 5 * sin(t * 2.1)
            ap = 0.32 * (1 - smooth(t / 0.64))
            lip -= 3 * yawn
        case .focused:
            let scan = -hold(0.06, 0.47, 0.09) + hold(0.54, 0.89, 0.105)
            let nod = beat(1.22, 0.155)
            lookX = scan * 14
            lookY = 3 + 8 * nod
            x = 4 * scan
            y = 7 * nod
            ap -= 0.7 * nod
            browLean += 8 * nod
            smile += 6 * hold(1.24, 2.45)
        case .hesitant:
            let glance = hold(0.48, 1.11) + 0.47 * hold(1.66, 2.42)
            lookX += 27 * glance
            roll += 9 * glance
            raise -= 15 * glance
            mx -= 22 * glance
            cant -= 23 * glance
            wave += 1.2 * sin(5 * t)
            l += 0.3 * glance
            r -= 0.28 * glance
            lookY = 3 + 2 * cos(5 * t)
        case .idea:
            let before = 1 - hold(0.42, 3.99, 0.17)
            let pop = beat(0.62, 0.14)
            let close = beat(0.4, 0.113)
            ap = max(0, ap - 0.67 * before - 0.38 * close)
            lookY = 6 * before - 6 * pop
            y = 7 * before - 9 * pop
            roll = -6 * before + 4 * pop
            size += 0.065 * pop
            browLift += 6 * pop - 9 * before
            browLean = -12 * before
            lip -= 12 * before + 7 * pop
            smile -= 7 * before + 6 * pop
            opening = 2 * before + 19 * hold(0.45, 1.34, 0.2) + 5 * pop
            smile += 7 * hold(1.28, 3.8)
            rays = hold(0.43, 1.71, 0.18)
        case .excited:
            let v = t.truncatingRemainder(dividingBy: 1.82)
            let hop = peak(v, 0.31, 0.11) + 0.76 * peak(v, 0.63, 0.12)
            y = -6 * hop + 2 * sin(t * 3.2)
            size += 0.045 * hop
            squash = -0.022 * hop
            roll = 3.6 * sin(t * 2.05)
            opening += 6 * hop
            blush += 0.26 * hop
        case .cheering:
            let prep = beat(0.19, 0.145)
            let punch = beat(0.48, 0.14) + 0.72 * beat(0.9, 0.12)
            squeeze = 1 - 0.95 * prep
            ap = 0.72
            flat = 0.33
            y = 8 * prep - 13 * punch
            squash = 0.065 * prep - 0.042 * punch
            size += 0.06 * punch
            roll += 6 * prep + 7 * beat(0.9, 0.18)
            opening += 7 * punch - 24 * prep
            rays = 0.92 * punch
            browLean += 10 * punch
        case .relieved:
            let inhale = beat(0.24, 0.22)
            let exhale = hold(0.34, 1.7, 0.45)
            y = -7 * inhale + 9 * exhale
            roll = 5 * exhale
            size += 0.035 * inhale - 0.055 * exhale
            ap = 0.62 * inhale + 0.37 * hold(2.1, 3.78, 0.4)
            bend = -10 * (1 - inhale)
            mx = 9 * exhale
            lip = 22 - 9 * exhale
            opening = 16 * exhale
            smile = 10 - 16 * exhale
            wind = hold(0.56, 1.55, 0.49)
            brow *= exhale
        case .shy:
            let peek = hold(1.22, 1.75, 0.14) + 0.75 * hold(2.54, 3.26)
            let hide = beat(0.53, 0.3)
            ap = 0.1 + 0.86 * peek
            bend = 12 - 10 * peek
            lookX -= 19 * peek
            lookY += 4 * hide - 9 * peek
            roll += 3 * hide - 6 * peek
            smile += 4 * hide
            size -= 0.035 * hide
            blush = 1 - 0.38 * peek
            y += 3 * hide
        case .giggling:
            let stifle = hold(0.23, 1.83, 0.27)
            let laugh = beat(1.23, 0.106) + 0.7 * beat(1.52, 0.095)
            ap = 0.48 * (1 - stifle)
            bend = 10 + 9 * stifle
            roll = 3 * stifle * sin(7 * u)
            y = 2 * stifle * sin(20 * u) - 4 * laugh
            shake = stifle * 0.66
            lip += 6 * laugh
            opening = 10 * laugh
            wave += 1.8 * sin(10 * t) - 4 * laugh
            blush += 0.17 * laugh
            mx = 4 * sin(5 * t)
        case .tongueOut:
            let tease = hold(0.21, 1.85, 0.19) + 0.9 * hold(2.6, 3.57, 0.18)
            r = 1 - tease
            roll = -3 - 7 * tease + 1.8 * sin(4 * t)
            l = 1 + 0.13 * tease
            tongue = tease * (1 + 0.14 * sin(10 * t))
            opening *= tease
            cant = -5 * tease
            y = -5 * beat(0.43, 0.19)
            mx = 4 * tease
        case .embarrassed:
            let avoid = hold(0.31, 2.35, 0.15)
            sweat = hold(0.32, 1.54, 0.57)
            ap -= 0.43 * avoid
            lookX = 3 - 18 * avoid
            lookY = 3 * avoid
            roll = -3 * avoid
            cant = -7 * avoid
            smile += 1.5 * sin(17 * u) * avoid
            mx = 5 * avoid
        case .puffed:
            let inflate = hold(0.12, 2.7, 0.42)
            let huff = beat(0.67, 0.16) + 0.72 * beat(1.13, 0.16)
            puff = 0.48 + 0.53 * inflate
            dist += 7 * inflate
            ap = 0.83 - 0.56 * huff
            size += 0.045 * inflate
            squash = 0.045 * inflate
            roll = 3.3 * huff * sin(15 * u)
            blush += 0.28 * huff
            browLean -= 6 * huff
            y = -4 * huff
        case .dizzy:
            let phase = 2.86 * t
            roll = 7 * sin(phase)
            x = 9 * cos(phase)
            y = 6 * sin(phase)
            lookX = -7 * sin(phase)
            wave += 1.5 * cos(phase * 2)
            mx = 6 * sin(phase + 0.25)
        case .smirk:
            let glance = hold(0.09, 3.58, 0.13)
            let smirk = hold(0.52, 3.18, 0.34)
            lookX = 15 * glance
            raise = 13 * glance + 3 * beat(1.1, 0.15)
            iris = 0.9 * glance
            ap = 1 - 0.28 * glance
            browLean = -9 * glance
            flat = 0.83 * glance
            roll = -5 * smirk
            hook = 16 * smirk
            cant = -5 * smirk
            mx = 6 * smirk
            lip = 21 + 15 * smirk
            smile = 4 + 7 * smirk
            glint = beat(1.02, 0.14)
        case .wink:
            let left = beat(0.23, 0.116) + beat(0.72, 0.113)
            let right = beat(0.46, 0.114) + beat(0.96, 0.115)
            let wink = hold(1.03, 1.4, 0.11) + hold(2.85, 3.05, 0.09)
            raise = 10 * (right - left) - 6 * wink
            browLift = 6 * (left + right) - 3
            r = 1 - wink
            l = 0.78 + wink * 0.23
            arch = 21 * wink
            roll = 2 + 4 * wink
            hook = -13 * wink
            cant = 4 + 6 * wink
            size = 1 + 0.073 * wink
            blush = 0.26 + 0.42 * wink
            glint = 0.75 * beat(1.24, 0.1)
        case .skeptical:
            let inspect = hold(0.15, 2.7, 0.18)
            let lift = hold(0.56, 2.3, 0.22)
            lookX = -13 * inspect
            lookY = -9 * beat(0.39, 0.19) + 4 * lift
            raise = -12 * lift
            r = 0.86 - 0.44 * lift
            roll = -5 * lift
            browArc = 2 + 7 * lift
            lip = 22 - 5 * lift
            cant = 11 * lift
            mx = 10 * lift
            y = -6 * inspect
            smile = 3 - 6 * lift
            flat = 0.28 + 0.48 * lift
        case .plotting:
            let scan = hold(0.06, 0.36, 0.09) - hold(0.39, 0.68, 0.08)
            let scheme = hold(0.65, 3.47, 0.26)
            lookX = 18 * scan
            iris = abs(scan)
            tilt = -23 * scheme
            browLean = -23 * scheme
            flat = 0.15 + 0.68 * scheme
            ap = 0.98 - 0.31 * scheme
            fang = scheme
            lip = 18 + 20 * scheme
            smile = 5 + 10 * scheme
            y = 7 * scheme
            size = 1 + 0.064 * scheme
            roll = 1.7 * scheme * sin(9 * u)
            shake = 0.36 * hold(1.24, 1.92)
        case .nailedIt:
            let snap = hold(0.23, 3.12, 0.15)
            let nod = beat(0.6, 0.123) + 0.58 * beat(0.88, 0.115)
            ap = 1 - snap
            bend = 16 * snap
            y = 10 * nod
            squash = 0.037 * nod
            roll = -5 * snap
            opening = 20 * snap
            lip = 24 + 18 * snap
            teeth = snap
            glint = 1.24 * beat(1.16, 0.144) + 0.64 * beat(2.77, 0.136)
        case .swagger:
            let drop = hold(0.28, 3.56, 0.23)
            let bounce = beat(0.69, 0.096)
            shades = max(0, drop - 0.048 * bounce)
            ap = 1 - 0.48 * drop
            glint = beat(0.85, 0.12)
            y = 6 * bounce + 3 * drop * cos(6 * u)
            roll = drop * (5 + 5 * sin(5 * u))
            x = drop * 12 * sin(5 * u - 0.33)
            cant = 9 * drop
            hook = -14 * drop
        case .whoMe:
            let left = hold(0.04, 0.4, 0.08)
            let right = hold(0.46, 0.86, 0.08)
            let me = hold(0.92, 2.9, 0.2)
            lookX = 17 * (right - left)
            roll = 5 * (right - left) + 9 * me
            x = 10 * (right - left)
            high = 24 + 10 * me
            browLift = 7 * me
            lip = 19 - 4 * me
            smile = 3 - 8 * me
            opening = 17 * me
            size = 1 + 0.09 * me
            y = -7 * beat(1.1, 0.16)
            raise = -4 * me
        case .innocent:
            let peek = hold(1.83, 2.16, 0.11)
            let breathe = beat(0.36, 0.18) + 0.52 * beat(0.78, 0.18)
            size = 1.045 + 0.05 * breathe
            cat = 1 - peek * 0.93
            roll = -6 + 1.55 * sin(3.4 * t)
            lookY = -3 - 3 * breathe
            lookX = 11 * peek
            doe = 1 - 0.3 * peek
            hook = 13 * peek
            r = 1 - 0.41 * peek
            blush = 0.74 + 0.15 * breathe
        case .peeking:
            let peek = hold(0.67, 1.52, 0.125) + 0.88 * hold(2.44, 2.93, 0.095)
            r = 0.58 * peek
            lookX = -15 * peek
            lookY = -3 * peek
            iris = peek
            raise = 10 * peek
            roll = 4 * peek
            bend = -9 + 5 * peek
            mx = 4 * peek
            hook = -17 * peek
            smile = 4 + 3 * peek
            brow = 0.22 + 0.61 * peek
        case .whistling:
            whistle = 0.9 + 0.1 * cos(5.52 * t)
            lookX = -12 + 23 * hold(1.42, 2.67, 0.16)
            lookY = -12 + 2 * cos(5.52 * t)
            roll = -4 + 2 * sin(5.52 * t)
            mx = 8 + 2 * cos(5.52 * t)
            y = 2 * sin(5.52 * t)
        case .offline:
            let freeze = hold(0.32, 2.56, 0.12)
            let restart = beat(2.78, 0.18)
            offline = freeze
            roll = 10 * freeze - 5 * restart
            slip = 6 * freeze
            y = 9 * freeze
            smile = 5 - 2 * freeze
            r = 1 - restart
            lookX = 13 * restart
            hook = -15 * hold(2.94, 3.8)
            dots = freeze
            wave = 3 * beat(0.38, 0.08)
        case .sneaking:
            let look = hold(0.08, 1.08, 0.1)
            let fake = beat(0.32, 0.13)
            let run = hold(0.48, 1.47, 0.37)
            let back = hold(1.37, 2.26, 0.22)
            lookX = 17 * look - 17 * back
            dash = beat(0.69, 0.19) + 0.6 * beat(1.63, 0.15)
            roll = -4 * fake + 8 * run - 6 * back
            // Leave room for the sticker edge and idle sway at maximum intensity.
            x = 20 * run - 9 * fake
            dist = 76 - 24 * run
            mx = -23 * beat(0.91, 0.18) + 16 * beat(1.85, 0.13)
            size = 1 - 0.26 * run
            y = 10 * fake - 12 * run
            hook = -12 * back
            cant = 7 * back
            ap = 0.93 - 0.35 * fake
            raise = 7 * back
            brow = 0.8 * back
        }

        y += rest * 2.1
        size += sin(t * 1.93 - 0.5) * 0.008
        // Both wink beats and the yawn already close the eyes on their own schedule.
        guard t > 0.7, expression != .sleepy, expression != .wink else { return }
        switch expression {
        case .smirk, .skeptical, .plotting, .nailedIt, .swagger, .whoMe, .innocent,
             .peeking, .whistling, .offline, .sneaking:
            guard u >= 2.3 else { return }
        default:
            break
        }
        let blink = max(
            peak(cycle, 1.68, 0.071),
            peak(cycle, 5.29, 0.075),
            0.93 * peak(cycle, 5.52, 0.06)
        )
        blinkLeft = min(1, blink * 1.38)
        blinkRight = blinkLeft
    }

    private static let phonemes: [(time: Double, lip: Double, opening: Double, smile: Double)] = [
        (0, 22, 2, 9), (0.10, 17, 23, -5), (0.23, 28, 8, 7), (0.32, 13, 20, -10),
        (0.50, 20, 3, 7), (0.56, 25, 0, 7), (0.74, 14, 18, -6), (0.90, 26, 9, 7),
        (1.07, 19, 21, 0), (1.17, 16, 0, 6), (1.32, 31, 14, 5), (1.51, 16, 19, -8),
        (1.67, 22, 2, 7), (1.75, 27, 13, 5), (1.92, 25, 0, 9), (2.32, 22, 2, 9)
    ]

    private mutating func speak(at time: Double) {
        let phase = time.truncatingRemainder(dividingBy: 2.32)
        for (a, b) in zip(Self.phonemes, Self.phonemes.dropFirst()) where phase <= b.time {
            let progress = smooth((phase - a.time) / (b.time - a.time))
            lip = a.lip + (b.lip - a.lip) * progress
            opening = a.opening + (b.opening - a.opening) * progress
            smile = a.smile + (b.smile - a.smile) * progress
            break
        }
        my = 43 - opening * 0.23
        roll = 2 + 3 * sin(3.1 * time)
        y = sin(time * 7) * 3
        brow = 0.69 * peak(phase, 1.4, 0.35)
    }
}

private func smooth(_ value: Double) -> Double {
    let x = min(1, max(0, value))
    return x * x * (3 - 2 * x)
}

private func peak(_ time: Double, _ center: Double, _ width: Double) -> Double {
    let distance = (time - center) / width
    return exp(-distance * distance)
}
