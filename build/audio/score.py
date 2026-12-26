"""The score. One family: G major / E minor and its neighbour modes, 96 BPM (arena 128 = 4:3).
Every cue quotes the main motif (rise a fourth, step up a third, fall back), so crossfades stay musical.
Melody: 'note:beats' per bar, '-' rests. Drums: 16 steps per bar, letters from instruments.DRUMS."""

A = """D5:1 G5:.5 A5:.5 B5:1.5 A5:.5 | A5:1 F#5:.5 E5:.5 D5:2 | E5:1 G5:.5 A5:.5 B5:1 D6:1 | C6:.5 B5:.5 A5:1 G5:2 |
D5:1 G5:.5 A5:.5 B5:1.5 D6:.5 | A5:1 B5:.5 A5:.5 F#5:2 | E5:.5 G5:.5 C6:1 B5:.5 A5:.5 G5:1 | A5:1 F#5:1 D5:1 -:1"""
A2 = A.rsplit("|", 2)[0] + "| E5:.5 G5:.5 C6:1 B5:.5 A5:.5 F#5:1 | G5:3 -:1"

CUES = {
    "lobby": dict(
        bpm=96, key="E minor", use="The Threshold, main theme",
        sections=[
            ("Em D C G Em D C D", A, "main"),
            ("Em D C G Em D C/D Em", A2, "full"),
            ("Em C G D Em C Am D", """E5:.5 B5:1 A5:.5 G5:1 E5:1 | C5:.5 G5:1 E5:.5 G5:2 | D5:.5 B5:1 A5:.5 B5:1 D6:1 | A5:3 -:1 |
             E5:.5 B5:1 A5:.5 G5:1 B5:1 | C6:1 B5:.5 A5:.5 G5:2 | A5:.5 B5:.5 C6:1 B5:1 A5:1 | F#5:1 A5:1 D6:2""", "break"),
            ("Em D C G Em D C/D Em", A2, "full"),
        ],
        lead="flute", second="bell", arp="kalimba", drums=("k.s.p.s.k.skp.s.", "k..hp.h..kkhp.h.", "s.s.p.s.s.s.p.s."),
        mix=dict(lead=.4, second=.22, arp=.36, pad=.46, bass=.5, drums=.34), verb=.34),
    "home": dict(
        bpm=96, key="G major", use="player sanctuaries, calm",
        sections=[
            ("Cmaj7 G Am7 G Cmaj7 G Am7 Dsus", """E5:1.5 G5:.5 B5:2 | D5:1.5 G5:.5 B5:1 A5:1 | C5:1.5 E5:.5 G5:1 A5:1 | B5:3 -:1 |
             E5:1.5 G5:.5 B5:1 D6:1 | B5:1.5 A5:.5 G5:2 | A5:1 G5:1 E5:1 C5:1 | D5:3 -:1""", "main"),
            ("Em7 Bm7 Cmaj7 G Em7 Bm7 Am7 D", """G5:1 E5:.5 G5:.5 B5:2 | A5:1 F#5:.5 D5:.5 F#5:2 | E5:1 G5:.5 C6:.5 B5:1 A5:1 | G5:3 -:1 |
             G5:1 E5:.5 G5:.5 B5:1 D6:1 | D6:1 B5:.5 A5:.5 F#5:2 | A5:1 B5:.5 C6:.5 E6:1 C6:1 | A5:2 D5:2""", "full"),
            ("Cmaj7 G Am7 G Cmaj7 G Am7 D", """E5:1.5 G5:.5 B5:2 | D5:1.5 G5:.5 B5:1 A5:1 | C5:1.5 E5:.5 G5:1 A5:1 | B5:3 -:1 |
             E5:1 G5:.5 A5:.5 B5:1.5 D6:.5 | B5:1.5 A5:.5 G5:2 | A5:1 G5:1 E5:1 F#5:1 | G5:2 D5:1 -:1""", "main"),
        ],
        lead="bell", second="flute", arp="kalimba", drums=("k...s...p.....s.", "k.....s.p...s.k.", "....s.......s..."),
        mix=dict(lead=.42, second=.2, arp=.34, pad=.46, bass=.42, drums=.24), verb=.3),
    "forest": dict(
        bpm=96, key="E dorian", use="Whispering Ruins, exploring",
        sections=[
            ("Em7 A Em7 A G D A Em", """E5:1 B5:1 A5:.5 G5:.5 A5:1 | E5:1 C#5:1 E5:2 | E5:1 B5:1 D6:.5 B5:.5 A5:1 | A5:1.5 G5:.5 E5:2 |
             G5:1 B5:1 D6:1.5 B5:.5 | A5:1 F#5:1 D5:2 | C#5:.5 E5:.5 A5:1 G5:.5 F#5:.5 E5:1 | E5:3 -:1""", "main"),
            ("C D Em Em C D G Bm", """G5:1.5 E5:.5 G5:1 C6:1 | B5:1 A5:1 F#5:2 | G5:1 B5:1 E6:1 D6:1 | B5:3 -:1 |
             C6:1.5 B5:.5 G5:1 E5:1 | F#5:1 A5:1 D6:1 C6:1 | B5:1 G5:1 D5:2 | F#5:1 A5:1 B5:2""", "break"),
            ("Em7 A Em7 A G D A Em", """E5:1 B5:1 A5:.5 G5:.5 A5:1 | E5:1 C#5:1 E5:2 | E5:1 B5:1 D6:.5 B5:.5 A5:1 | A5:1.5 G5:.5 E5:2 |
             G5:1 A5:.5 B5:.5 D6:1.5 E6:.5 | D6:1 A5:1 F#5:2 | A5:1 G5:.5 F#5:.5 E5:1 C#5:1 | E5:3 -:1""", "full"),
        ],
        lead="flute", second="marimba", arp="kalimba", drums=("k..w..W.k.w...W.", "k.sw.sW.k.wsp.Ws", "...w..W...w..W.."),
        mix=dict(lead=.34, second=.26, arp=.4, pad=.36, bass=.46, drums=.3), verb=.32),
    "desert": dict(
        bpm=96, key="E phrygian dominant", use="Ashen Abyss",
        sections=[
            ("E E F E E Dm F E", """E5:.5 F5:.5 G#5:1 A5:.5 G#5:.5 F5:.5 E5:.5 | B5:1.5 A5:.5 G#5:2 | A5:.5 C6:.5 B5:.5 A5:.5 A5:1 F5:1 | G#5:.5 F5:.5 E5:3 |
             E5:.5 F5:.5 G#5:1 B5:1 C6:1 | D6:1 C6:.5 A5:.5 F5:.5 A5:.5 D5:1 | C6:.5 B5:.5 A5:1 F5:.5 A5:.5 C6:1 | G#5:.5 F5:.5 E5:2 -:1""", "main"),
            ("Am G F E Am G F E", """A5:1 E5:.5 A5:.5 C6:1 B5:.5 A5:.5 | B5:1 G5:.5 A5:.5 B5:1 D6:1 | C6:1 A5:.5 F5:.5 A5:2 | G#5:1 B5:.5 G#5:.5 E5:2 |
             A5:.5 C6:.5 E6:1 D6:.5 C6:.5 B5:.5 A5:.5 | D6:1 B5:1 G5:2 | A5:.5 B5:.5 C6:1 B5:.5 A5:.5 F5:1 | E5:3 -:1""", "full"),
            ("E E F E E Dm F E", """E5:.5 F5:.5 G#5:1 A5:.5 G#5:.5 F5:.5 E5:.5 | B5:1.5 A5:.5 G#5:2 | A5:.5 C6:.5 B5:.5 A5:.5 A5:1 F5:1 | G#5:.5 F5:.5 E5:3 |
             E5:.5 F5:.5 G#5:1 B5:1 E6:1 | D6:1 C6:.5 A5:.5 F5:1 D5:1 | C6:.5 B5:.5 A5:1 F5:.5 A5:.5 C6:1 | B5:.5 G#5:.5 E5:2 -:1""", "main"),
        ],
        lead="pluck", second="flute", arp="marimba", drums=("D.K...K.D...K.s.", "D.Ks..KsD.s.K.KK", "D.....K.D...K..."),
        mix=dict(lead=.5, second=.16, arp=.2, pad=.36, bass=.46, drums=.42), verb=.22),
    "frost": dict(
        bpm=96, key="E minor / C lydian", use="Celestial Spires and The Void",
        sections=[
            ("Cmaj7 D Bm7 Em7 Cmaj7 D G D", """B5:2 G5:1 E5:1 | F#5:2 A5:2 | D6:2 B5:1 A5:1 | B5:3 G5:1 | E6:2 D6:1 B5:1 | A5:2 F#5:2 | G5:1 A5:1 B5:1 D6:1 | A5:4""", "break"),
            ("Am7 Bm7 C D Am7 Bm7 C D", """C6:1.5 B5:.5 G5:2 | D6:1.5 B5:.5 F#5:2 | E6:1 D6:1 C6:1 G5:1 | F#5:2 A5:2 |
             C6:1.5 B5:.5 E6:2 | D6:1.5 A5:.5 B5:2 | G5:1 B5:1 C6:1 E6:1 | D6:3 -:1""", "main"),
            ("Cmaj7 D Bm7 Em7 Cmaj7 D G D", """B5:2 G5:1 E5:1 | F#5:2 A5:2 | D6:2 B5:1 A5:1 | B5:3 G5:1 | D5:1 G5:.5 A5:.5 B5:1.5 D6:.5 | A5:2 F#5:2 | G5:1 A5:1 B5:1 G5:1 | A5:3 -:1""", "full"),
        ],
        lead="bell", second="flute", arp="bell", drums=("k.......p.......", "k...h...p...h.k.", "........p......."),
        mix=dict(lead=.44, second=.2, arp=.15, pad=.6, bass=.4, drums=.24), verb=.42),
    "arena": dict(
        bpm=128, key="E minor", use="Eclipse Colosseum and world events",
        sections=[
            ("Em C G D Em C Am B", """B4:1 E5:.5 F#5:.5 G5:1.5 F#5:.5 | E5:1 G5:.5 F#5:.5 E5:2 | D5:1 G5:.5 A5:.5 B5:1 D6:1 | A5:3 F#5:1 |
             B4:1 E5:.5 F#5:.5 G5:1.5 B5:.5 | C6:1 B5:.5 A5:.5 G5:2 | A5:.5 B5:.5 C6:1 B5:1 A5:1 | B5:2 D#5:1 F#5:1""", "main"),
            ("Em C G D Em C Am B", """B4:1 E5:.5 F#5:.5 G5:1.5 F#5:.5 | E5:1 G5:.5 F#5:.5 E5:2 | D5:1 G5:.5 A5:.5 B5:1 D6:1 | A5:3 F#5:1 |
             B4:1 E5:.5 F#5:.5 G5:1.5 B5:.5 | C6:1 B5:.5 A5:.5 G5:2 | A5:.5 B5:.5 C6:1 E6:1 C6:1 | B5:3 -:1""", "full"),
            ("C D Em Em C D B B", """G5:2 E5:1 G5:1 | A5:2 F#5:1 A5:1 | B5:1.5 A5:.5 G5:1 E5:1 | B5:3 -:1 |
             C6:2 G5:1 C6:1 | D6:2 A5:1 D6:1 | D#6:2 B5:2 | F#5:1 A5:1 B5:2""", "break"),
            ("Em C G D Em C B Em", """B4:1 E5:.5 F#5:.5 G5:1.5 F#5:.5 | E5:1 G5:.5 F#5:.5 E5:2 | D5:1 G5:.5 A5:.5 B5:1 D6:1 | A5:3 F#5:1 |
             B4:1 E5:.5 F#5:.5 G5:1.5 B5:.5 | C6:1 B5:.5 A5:.5 G5:2 | F#5:1 B5:.5 A5:.5 F#5:1 D#5:1 | E5:3 -:1""", "full"),
        ],
        lead="brass", second="bell", arp="marimba", drums=("k..kn..tk.k.n.tT", "k.hkn.h.k.kkn.hT", "t..t..t.T..T..t."),
        mix=dict(lead=.3, second=.16, arp=.24, pad=.3, bass=.55, drums=.46), verb=.18),
}
