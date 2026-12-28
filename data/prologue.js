// Where the camera and the cast stand for the opening scene. Plain numbers: the words are in src/data/dialogue.js (PROLOGUE).
// Meters: +x east, +z south, +y up. A shot runs for as long as the lines that name it, and moves from its first frame to its last.
//   from, to       where the camera is at the start and the end
//   look, lookTo   what it is pointed at. lookTo left out: it stays on `look`
//   fov            how wide. 74 is Howard's own eyes
//   cast           which line-up from PROLOGUE_CAST is on the street

export const PROLOGUE_SHOTS = {
  // Over the bricked-up underpass, looking east down the whole block.
  town: { from: [-37.6, 9.6, 0.8], to: [-33.4, 6.4, 0.4], look: [-6, 2.2, 0], lookTo: [2, 2.6, 0], fov: 58, cast: 'car' },
  // The poster on the front of the Majestic.
  poster: { from: [-12.0, 1.72, -5.2], to: [-12.75, 1.76, -6.55], look: [-13.2, 1.78, -7.7], fov: 42, cast: 'car' },
  // A stoop with cloth on the rail and salt on the step.
  cloth: { from: [-31.9, 0.82, -4.9], to: [-32.5, 1.0, -5.7], look: [-33.6, 0.86, -7.5], fov: 46, cast: 'car' },
  // The only sign still lit, and two men arguing under it.
  liquor: { from: [-15.5, 1.5, -2.4], to: [-11.5, 1.62, -0.6], look: [-6.4, 2.9, 7.6], lookTo: [-5.6, 3.3, 7.6], fov: 52, cast: 'car' },
  // By Howard's sedan, at the west end.
  jess: { from: [-31.25, 1.5, 0.75], to: [-31.4, 1.52, 0.95], look: [-32.55, 1.52, 2.3], fov: 40, cast: 'car' },
  miles: { from: [-32.25, 1.46, 0.95], to: [-32.1, 1.48, 1.05], look: [-30.55, 1.5, 1.45], fov: 40, cast: 'car' },
  howard: { from: [-31.75, 1.5, 2.05], to: [-31.7, 1.52, 1.9], look: [-31.55, 1.6, 0.35], fov: 40, cast: 'car' },
  wide: { from: [-28.2, 1.25, -1.7], to: [-28.7, 1.3, -1.4], look: [-31.6, 1.3, 1.5], fov: 50, cast: 'car' },
  // Howard by himself, with the street in front of him.
  alone: { from: [-28.9, 2.0, 2.3], to: [-27.3, 1.74, 1.75], look: [-12, 1.7, 1.2], lookTo: [-8, 1.6, 1], fov: 56, cast: 'alone' },
};

/** Who stands where. Anyone not in a line-up is out of sight. pose: idle | lean | clutch | shield. */
export const PROLOGUE_CAST = {
  car: {
    howard: { x: -31.55, y: 0, z: 0.35, yaw: 0.12, pose: 'idle' },
    // Against the side of his car, because it was there.
    jess: { x: -32.55, y: 0, z: 2.42, yaw: Math.PI - 0.5, pose: 'lean' },
    miles: { x: -30.55, y: 0, z: 1.45, yaw: Math.PI + 0.75, pose: 'shield' },
  },
  alone: {
    howard: { x: -26, y: 0, z: 1.5, yaw: Math.PI / 2, pose: 'idle' },
  },
};

/** The card over the first shot: small line, big line, line under it. */
export const PROLOGUE_CARD = ['Marrow Creek, Pennsylvania', 'Tuesday, March 3, 2026', '8:31 PM. Twenty-one minutes before.'];
