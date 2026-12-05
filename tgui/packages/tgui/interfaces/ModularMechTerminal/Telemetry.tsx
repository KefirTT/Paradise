import { useState } from 'react';
import type { BooleanLike } from 'tgui-core/react';
import { ChassisShape } from './ChassisShape';

const hitPoints = new Intl.NumberFormat('ru-RU', { maximumFractionDigits: 1 });

const zones = {
  head: { name: 'Голова', side: 'left', row: 0, wire: 'M144 39h80l15-11h50' },
  chest: {
    name: 'Корпус',
    side: 'right',
    row: 0,
    wire: 'M456 39h-77l-31 30h-17',
  },
  r_arm: {
    name: 'Правая рука',
    side: 'left',
    row: 1,
    wire: 'M144 119h63l11-10h9',
  },
  l_arm: {
    name: 'Левая рука',
    side: 'right',
    row: 1,
    wire: 'M456 119h-63l-11-10h-9',
  },
  r_leg: {
    name: 'Правая нога',
    side: 'left',
    row: 2,
    wire: 'M144 199h79l18-12h20',
  },
  l_leg: {
    name: 'Левая нога',
    side: 'right',
    row: 2,
    wire: 'M456 199h-79l-18-12h-20',
  },
} as const;
export type Zone = keyof typeof zones;

const faultTypes = {
  electronics: { name: 'Повреждение электроники', glyph: 'ϟ' },
  armor_breach: { name: 'Пробой брони', glyph: '∕' },
  node_failure: { name: 'Отказ узла', glyph: '×' },
} as const;
type Fault = keyof typeof faultTypes;
type Module = {
  id: string;
  name: string;
  sprite: string;
  wired: BooleanLike;
  hp: number;
  max: number;
};
export type Reading = {
  name: string;
  series: string;
  armor: number;
  maxArmor: number;
  hp: number;
  max: number;
  connected?: BooleanLike;
  operational?: BooleanLike;
  specialized?: BooleanLike;
  incomplete?: BooleanLike;
  modules: Module[];
  faults: Fault[];
};
export type Scan = { chest: Reading } & Partial<Record<Zone, Reading | null>>;

function condition(part?: Reading | null) {
  if (!part) return { tone: 'empty', text: 'Не установлено' };
  if (part.connected !== undefined && !part.connected)
    return { tone: 'offline', text: 'Нет подключения' };
  if (part.operational !== undefined && !part.operational)
    return { tone: 'offline', text: 'Узел отключён' };
  if (part.incomplete) return { tone: 'warn', text: 'Неполная комплектация' };
  if (
    part.faults.length ||
    part.armor < part.maxArmor ||
    part.hp < part.max ||
    part.modules.some((m) => !m.wired || m.hp < m.max)
  ) {
    return { tone: 'warn', text: 'Требует осмотра' };
  }
  return { tone: 'ready', text: 'Исправно' };
}

// An intact plate keeps the normal display color. Damage runs from yellow to red.
function armorColor(part?: Reading | null) {
  if (!part?.maxArmor || part.armor >= part.maxArmor) return 'var(--ice)';
  const fraction = Math.max(0, part.armor / part.maxArmor);
  return `hsl(${Math.round(52 * fraction)} 91% 64%)`;
}

type Selection = { zone: Zone; marker: string };
export function Telemetry({
  parts,
  hatchOpen,
}: {
  parts: Scan;
  hatchOpen: boolean;
}) {
  const [selection, setSelection] = useState<Selection>();
  function toggleMarker(zone: Zone, marker: string) {
    setSelection((current) =>
      current?.zone === zone && current.marker === marker
        ? undefined
        : { zone, marker },
    );
  }
  const reading = selection && parts[selection.zone];
  const module = reading?.modules.find((m) => m.id === selection?.marker);
  const fault = reading?.faults.find((f) => f === selection?.marker);
  const present = (Object.keys(zones) as Zone[]).filter(
    (zone) => zone in parts,
  );
  return (
    <section className="MMT-screen MMT-telemetry" aria-label="Телеметрия">
      <header className="MMT-sectionHead">
        <h2>Телеметрия</h2>
      </header>
      <div className="MMT-scan">
        <svg
          className="MMT-schema"
          viewBox="0 0 600 250"
          preserveAspectRatio="none"
          role="img"
          aria-label="Схема шасси, вид спереди"
        >
          <g fill="none" className="scan-guides" aria-hidden="true">
            <path d="M300 11v226 M201 218h198" strokeDasharray="2 6" />
            <path d="M196 68V46l15-15h37m104 0h37l15 15v22M196 173v25l15 15h25m128 0h25l15-15v-25" />
            <ellipse cx="300" cy="226" rx="86" ry="10" />
            <ellipse cx="300" cy="226" rx="101" ry="14" strokeDasharray="3 6" />
          </g>
          {present.map((zone) => {
            const state = condition(parts[zone]);
            return (
              <g
                key={zone}
                className={`MMT-part ${state.tone}`}
                style={{ color: `var(--outline, ${armorColor(parts[zone])})` }}
              >
                <path className="lead" d={zones[zone].wire} />
                <g className="shell" transform="translate(124 4)">
                  <ChassisShape
                    zone={zone}
                    part={parts[zone]}
                    dome={!('head' in parts)}
                    hatchOpen={hatchOpen}
                  />
                </g>
              </g>
            );
          })}
        </svg>
        {present.map((zone) => {
          const info = zones[zone],
            part = parts[zone],
            state = condition(part);
          return (
            <div
              key={zone}
              className={`MMT-callout ${info.side} ${state.tone}`}
              style={{ gridRow: info.row + 1 }}
            >
              <div className="zone-name">
                {info.name}
                {part && (
                  <b
                    title="Прочность брони"
                    style={{ color: armorColor(part) }}
                  >
                    {hitPoints.format(part.armor)}/{part.maxArmor}
                  </b>
                )}
              </div>
              {part && (
                <div className="zone-frame">
                  Каркас{' '}
                  <b>
                    {hitPoints.format(part.hp)}/{part.max}
                  </b>
                </div>
              )}
              <div className="MMT-markers">
                {part?.modules.map((m) => (
                  <button
                    key={m.id}
                    type="button"
                    className={`MMT-mark square ${!m.wired || m.hp < m.max ? 'warn' : 'ready'}`}
                    title={`${m.name} · ${m.hp}/${m.max} HP${m.wired ? '' : ' · отключён'}`}
                    aria-label={`${info.name} — ${m.name}`}
                    aria-pressed={
                      zone === selection?.zone && selection.marker === m.id
                    }
                    onClick={() => toggleMarker(zone, m.id)}
                  >
                    <img src={m.sprite} alt="" />
                  </button>
                ))}
                {part?.faults.map((f) => (
                  <button
                    key={f}
                    type="button"
                    className="MMT-mark circle failed"
                    aria-label={`${info.name} — ${faultTypes[f].name}`}
                    aria-pressed={
                      zone === selection?.zone && selection.marker === f
                    }
                    onClick={() => toggleMarker(zone, f)}
                  >
                    {faultTypes[f].glyph}
                  </button>
                ))}
              </div>
              <small>{state.text}</small>
            </div>
          );
        })}
      </div>
      {selection && (module || fault) && (
        <div className="MMT-detail" aria-live="polite">
          <div>
            <span>{zones[selection.zone].name}</span>
            <strong>
              {module ? module.name : fault && faultTypes[fault].name}
            </strong>
          </div>
          {module && (
            <div>
              <span>Целостность модуля</span>
              <b>
                {module.hp} / {module.max}
              </b>
            </div>
          )}
        </div>
      )}
    </section>
  );
}
