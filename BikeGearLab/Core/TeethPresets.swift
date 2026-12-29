import Foundation

struct TeethPreset: Identifiable, Hashable, Sendable {
    let label: String
    let teeth: String

    var id: String { teeth }

    static let chainrings: [TeethPreset] = [
        TeethPreset(label: "Standard Double (53/39)", teeth: "53, 39"),
        TeethPreset(label: "Mid-Compact (52/36)", teeth: "52, 36"),
        TeethPreset(label: "Compact (50/34)", teeth: "50, 34"),
        TeethPreset(label: "SRAM AXS (48/35)", teeth: "48, 35"),
        TeethPreset(label: "Gravel 2x (46/30)", teeth: "46, 30"),
        TeethPreset(label: "SRAM Wide (43/30)", teeth: "43, 30"),
        TeethPreset(label: "Gravel 1x (42T)", teeth: "42"),
        TeethPreset(label: "Gravel 1x (40T)", teeth: "40"),
        TeethPreset(label: "MTB 1x (32T)", teeth: "32"),
        TeethPreset(label: "Touring Triple (48/36/26)", teeth: "48, 36, 26"),
    ]

    static let cassettes: [TeethPreset] = [
        TeethPreset(label: "11-28 (11-speed)", teeth: "11, 12, 13, 14, 15, 17, 19, 21, 23, 25, 28"),
        TeethPreset(label: "11-32 (11-speed)", teeth: "11, 12, 13, 14, 15, 17, 19, 21, 24, 28, 32"),
        TeethPreset(label: "11-34 (11-speed)", teeth: "11, 13, 15, 17, 19, 21, 23, 25, 27, 30, 34"),
        TeethPreset(label: "11-34 (12-speed)", teeth: "11, 12, 13, 14, 15, 17, 19, 21, 24, 27, 30, 34"),
        TeethPreset(label: "10-33 (12-speed)", teeth: "10, 11, 12, 13, 14, 15, 17, 19, 21, 24, 28, 33"),
        TeethPreset(label: "10-36 (12-speed)", teeth: "10, 11, 12, 13, 15, 17, 19, 21, 24, 28, 32, 36"),
        TeethPreset(label: "10-44 XPLR (12-speed)", teeth: "10, 11, 13, 15, 17, 19, 21, 24, 28, 32, 38, 44"),
        TeethPreset(label: "10-51 MTB (12-speed)", teeth: "10, 12, 14, 16, 18, 21, 24, 28, 32, 36, 42, 51"),
    ]
}
