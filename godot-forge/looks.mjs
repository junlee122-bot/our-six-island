// What each friend is made to measure with, beyond the modelled pieces.
// Glasses: eye centre (x, y), half width and height of a lens, box 2 = round … 4 = square.
/** The mannequin everyone is brought to, taken from 승준 and 민재: face width with ears, fingertip from the middle, fingertip and chin height, skin. */
export const FIT = { face: 0.73, reach: 0.43, hand: 0.5, chin: 0.848, skin: [250, 206, 185] };
export const LOOKS = {
  // cherry, as drawn: softer and rosier than the model gave
  dowon: { hair: { of: 118, to: [206, 62, 72], pow: 0.9 } },
  // slim warm-brown frames, a little squared
  gangjae: { glasses: { x: 0.152, y: 1.032, w: 0.112, h: 0.096, box: 2.7, r: 0.0062, colour: [74, 44, 30], top: 1.45 } },
  // fine rose-gold wire, round
  minseo: { glasses: { x: 0.147, y: 1.022, w: 0.11, h: 0.104, box: 2.05, r: 0.0036, colour: [196, 142, 112], top: 1 } },
  // light black frames with a firmer brow line
  minjae: { glasses: { x: 0.146, y: 1.03, w: 0.114, h: 0.092, box: 2.4, r: 0.0048, colour: [30, 28, 34], top: 1.7 } },
  // the model painted the brows three times as heavy as anyone else's
  hohyeon: { brow: { lo: 1.107, hi: 1.19, half: 0.0125 } },
  // brown that can be told from black in the shade; brows a little finer
  yuchan: { hair: { of: 48, to: [92, 60, 47], pow: 0.9 }, brow: { lo: 1.107, hi: 1.2, half: 0.0145 } },
};
