import type { KeyboardEvent } from 'react';
import {
  SEPARATE_LOWERS,
  SEPARATE_SHOES,
  SEPARATE_UPPERS,
  SEPARATE_WASHES,
  TOP_COLORS,
  type Separates,
} from '../lounge-look';
import { Glyph } from '../ui/Glyph';

type Piece = Separates['upper' | 'lower' | 'shoes'];

// Rows of three garments alternate with four or eight colours. A narrow
// closet can wrap a palette, so use actual positions for vertical movement.
function navigate(e: KeyboardEvent<HTMLButtonElement>) {
  if (!['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown'].includes(e.key))
    return;
  const panel = e.currentTarget.closest('.l-separates');
  if (!panel) return;
  e.preventDefault();
  const buttons = [...panel.querySelectorAll('button')];
  const at = buttons.indexOf(e.currentTarget);
  if (e.key === 'ArrowLeft' || e.key === 'ArrowRight') {
    buttons[at + (e.key === 'ArrowLeft' ? -1 : 1)]?.focus();
    return;
  }
  const from = e.currentTarget.getBoundingClientRect();
  const sign = e.key === 'ArrowUp' ? -1 : 1;
  const candidates = buttons
    .map((button) => {
      const box = button.getBoundingClientRect();
      const dy = (box.top - from.top) * sign;
      const dx = Math.abs(
        box.left + box.width / 2 - (from.left + from.width / 2),
      );
      return { button, dy, dx };
    })
    .filter(({ dy }) => dy > 0);
  candidates.sort((a, b) => a.dy - b.dy || a.dx - b.dx);
  candidates[0]?.button.focus();
}

export function separatesName(layers: Separates, full = false) {
  const upper = SEPARATE_UPPERS.find((v) => v.id === layers.upper)!.name;
  const lower = SEPARATE_LOWERS.find((v) => v.id === layers.lower)!.name;
  if (!full) return upper + ' · ' + lower;
  const tint = TOP_COLORS.find((v) => v.id === layers.color)!.name;
  const wash = SEPARATE_WASHES.find((v) => v.id === layers.wash)!.name;
  const shoes = SEPARATE_SHOES.find((v) => v.id === layers.shoes)!.name;
  return `${tint} ${upper} · ${wash} ${lower} · ${shoes}`;
}

// Tiny flat lays of just the selected garment. Avoid composing nine more
// dressed avatars or refetching any character art for the picker.
function Garment({ id, tint }: { id: Piece; tint?: string }) {
  const ivory = '#fff6e5';
  const trim =
    tint === '#323b43' || tint === '#344b69' || tint === '#414652'
      ? ivory
      : '#513928';
  const shoe = id === 'high' ? '#303a54' : id === 'black' ? '#343136' : ivory;
  return (
    <svg
      width="36"
      height="36"
      aria-hidden="true"
      viewBox="0 0 40 40"
      stroke="#493525"
      strokeWidth="1.55"
      strokeLinecap="round"
      strokeLinejoin="round"
      fill={tint}
    >
      {id === 'hoodie' && (
        <>
          <path d="M13 10Q12 3 20 3Q28 3 27 10L32 12Q35 16 37 31L31 33L28 24V36H12V24L9 33L3 31Q5 16 8 12Z" />
          <path d="M13 10L20 14L27 10Q20 4 13 10" fill={trim} opacity=".5" />
          <path
            d="M17 14V20M23 14V19M14 27Q17 26 17 23H23Q23 26 26 27V30H14Z"
            stroke={trim}
            strokeWidth="1.2"
          />
          <path
            d="M12 33H28M4 28L10 30M30 30L36 28"
            stroke={trim}
            opacity=".55"
          />
        </>
      )}
      {id === 'tee' && (
        <>
          <path d="M13 6Q20 13 27 6L38 12L33 21L29 19V34H11V19L7 21L2 12Z" />
          <path d="M12 7Q20 17 28 7M11 31H29" stroke={trim} opacity=".6" />
          <path
            d="M24 20V17Q20 17 20 14Q24 14 24 17Q24 13 28 13Q28 17 24 17"
            fill="#92bb6b"
            stroke="#395c39"
            strokeWidth="1"
          />
        </>
      )}
      {id === 'varsity' && (
        <>
          <path
            d="M12 8Q7 8 5 15L2 31L8 33L14 18H26L32 33L38 31L35 15Q33 8 28 8Z"
            fill={ivory}
          />
          <path d="M9 10L14 7L15 4H25L26 7L31 10Q27 21 30 35H10Q13 21 9 10Z" />
          <path
            d="M15 5Q20 13 25 5M10 32H30M3 28L9 30M31 30L37 28"
            stroke={ivory}
          />
          <path d="M20 10V31" stroke={trim} opacity=".75" />
          <path
            d="M23 14H25Q28.5 15 25 17Q29 19 25 20H23ZM23 17H25"
            stroke={trim}
          />
        </>
      )}
      {(id === 'shorts' || id === 'jeans' || id === 'joggers') && (
        <>
          {id === 'shorts' ? (
            <path d="M9 9H31L35 30H22L20 23L18 30H5Z" />
          ) : id === 'jeans' ? (
            <path d="M9 4H31L33 36H22L20 18L18 36H7Z" />
          ) : (
            <path d="M9 4H31Q34 16 31 32L30 37H23L20 18L17 37H10L9 32Q6 16 9 4Z" />
          )}
          <path
            d={
              id === 'shorts'
                ? 'M9 13H31M9 19Q14 18 14 13M31 19Q26 18 26 13M6 27H18M22 27H34M20 13V19'
                : 'M9 8H31M9 14Q14 13 14 8M31 14Q26 13 26 8M10 33H17M23 33H30M20 8V14'
            }
            stroke={trim}
            strokeWidth="1.2"
            opacity=".75"
          />
          {id === 'joggers' && (
            <path d="M18 8L17 16M22 8L23 14" stroke={ivory} />
          )}
        </>
      )}
      {(id === 'ivory' || id === 'black' || id === 'high') && (
        <>
          <path
            d={
              id === 'high'
                ? 'M5 29V9L17 8L21 17L28 22Q36 22 36 29Z'
                : 'M5 29V15Q12 19 17 13L27 21Q36 22 36 29Z'
            }
            fill={shoe}
          />
          <path d="M4 28H37L36 32H5Z" fill={ivory} />
          <path
            d="M18 18L21 16M21 21L24 19M24 23L27 21"
            stroke={
              id === 'high' ? '#ff8672' : id === 'black' ? ivory : '#976648'
            }
          />
          <path
            d="M7 25H18M8 23H14"
            stroke={id === 'ivory' ? '#a69174' : ivory}
          />
        </>
      )}
    </svg>
  );
}

export function SeparatePicker({
  layers,
  onChange,
}: {
  layers: Separates;
  onChange: (layers: Separates) => void;
}) {
  return (
    <div className="l-separates" data-testid="wardrobe-separates">
      {(
        [
          ['upper', '상의', SEPARATE_UPPERS, 'color', TOP_COLORS],
          ['lower', '하의', SEPARATE_LOWERS, 'wash', SEPARATE_WASHES],
          ['shoes', '신발', SEPARATE_SHOES],
        ] as const
      ).map(([part, title, choices, shade, palette]) => {
        const swatch = shade && palette?.find((v) => v.id === layers[shade]);
        return (
          <div key={part} className="l-separate-row">
            <div className="l-separate-label">
              <strong>{title}</strong>
              {swatch && <small>{swatch.name}</small>}
            </div>
            <div>
              <div className="l-separate-pieces">
                {choices.map(({ id, name }) => (
                  <button
                    type="button"
                    key={id}
                    onKeyDown={navigate}
                    aria-pressed={layers[part] === id}
                    onClick={() => onChange({ ...layers, [part]: id })}
                  >
                    <Garment id={id} tint={swatch?.hex} />
                    <span>{name}</span>
                  </button>
                ))}
              </div>
              {shade && palette && (
                <div className="l-separate-dyes">
                  {palette.map(({ id, name, hex }) => (
                    <button
                      key={id}
                      type="button"
                      aria-label={title + ' 색 ' + name}
                      onKeyDown={navigate}
                      title={name}
                      aria-pressed={layers[shade] === id}
                      onClick={() => onChange({ ...layers, [shade]: id })}
                    >
                      <span style={{ backgroundColor: hex }}>
                        {layers[shade] === id && (
                          <Glyph name="check" size={16} />
                        )}
                      </span>
                    </button>
                  ))}
                </div>
              )}
            </div>
          </div>
        );
      })}
    </div>
  );
}
