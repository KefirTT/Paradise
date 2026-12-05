import { Slider } from 'tgui-core/components';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../../backend';

type Cassette = {
  id: string;
  enabled: BooleanLike;
  hp: number;
  max: number;
  charge: number;
  capacity: number;
  output: number;
};

const reactorFields = {
  fuel: 'Топливо',
  fuelAmount: 'Количество топлива',
  fuelTime: 'До исчерпания топлива',
  temperature: 'Температура',
  output: 'Выработка энергии',
} as const;

type Reactor = {
  wired: BooleanLike;
  id: string;
  model: string;
  hp: number;
  max: number;
  fuel: string;
  fuelAmount: number;
  capacity: number;
  fuelTime: number;
  temperature: number;
  output: number;
  peakOutput: number;
  running: BooleanLike;
  cooling: BooleanLike;
  coolantSetting: number;
  coolantFlow: number;
  canStart: BooleanLike;
  warningTemp: number;
  criticalTemp: number;
};
type ReactorField = keyof typeof reactorFields;

function reactorStartStatus(reactor: Reactor) {
  if (!reactor.wired) return 'Не подключён';
  if (reactor.running) return 'Работает';
  if (!reactor.canStart) {
    return reactor.fuelAmount ? 'Нет силовой платы' : 'Нет топлива';
  }
  return 'Готов к пуску';
}

export type PowerReadings = {
  rodSlots: number;
  rods: number;
  charge: number;
  capacity: number;
  cassettes: Cassette[];
  reactors: Reactor[];
};
type SwitchCassette = (id: string, enabled: boolean) => void;
export const switchTypes = {
  neural: ['Нейросвязь', 'Передача команд пилота'],
  drive: ['Ходовая', 'Приводы ног и поворота корпуса'],
  manipulators: ['Манипуляторы', 'Приводы рук и навесных инструментов'],
  hatch: ['Люк кабины', 'Привод крышки корпуса'],
  magnets: ['Магнитные подкладки', 'Сцепление ног с полом'],
} as const;
export type SwitchId = keyof typeof switchTypes;
export type Control = { id: SwitchId; on: BooleanLike; available: BooleanLike };
export const fmt = new Intl.NumberFormat('ru-RU', { maximumFractionDigits: 2 });
const prefixes = [
  [1e9, 'Г'],
  [1e6, 'М'],
  [1e3, 'к'],
] as const;

// Stock cells expose joules; their measured discharge in joules per second is watts.
export function quantity(value: number, unit: 'Вт' | 'Дж') {
  if (value >= 1e31) return '∞';
  for (const [scale, prefix] of prefixes) {
    if (value >= scale) return `${fmt.format(value / scale)} ${prefix}${unit}`;
  }
  return `${fmt.format(value)} ${unit}`;
}
const percent = (value: number, max: number) =>
  max ? Math.round((100 * value) / max) : 0;

export function PowerRocker({
  label,
  on,
  disabled = false,
  change,
}: {
  label: string;
  on: boolean;
  disabled?: boolean;
  change: () => void;
}) {
  return (
    <button
      type="button"
      className="MMD-rocker"
      role="switch"
      aria-label={label}
      aria-checked={on}
      disabled={disabled}
      onClick={change}
    >
      <span className="marks" aria-hidden="true">
        <i>O</i>
        <i>I</i>
      </span>
      <span className="track" aria-hidden="true">
        <i className="arm">
          <i className="grip" />
        </i>
      </span>
    </button>
  );
}

function BatteryBay({
  rod,
  slot,
  onSwitch,
}: {
  rod?: Cassette;
  slot: number;
  onSwitch: SwitchCassette;
}) {
  const name = `Гнездо ${String(slot).padStart(2, '0')}`;
  if (!rod) {
    return (
      <section className="MMD-bay absent">
        <h2>{name}</h2>
        <span>Нет кассеты</span>
      </section>
    );
  }
  return (
    <section className="MMD-bay" aria-label={name}>
      <div className="MMD-cassette">
        <header>
          <h2>{name}</h2>
          <span className={rod.enabled ? 'connected' : ''}>
            {rod.enabled ? 'Подключена' : 'Отключена'}
          </span>
        </header>
        <dl className="MMD-readings">
          <div>
            <dt>Заряд · {percent(rod.charge, rod.capacity)}%</dt>
            <dd>
              {quantity(rod.charge, 'Дж')}{' '}
              <small>/ {quantity(rod.capacity, 'Дж')}</small>
            </dd>
          </div>
          <div>
            <dt>Прочность</dt>
            <dd>
              {fmt.format(rod.hp)} <small>/ {fmt.format(rod.max)} HP</small>
            </dd>
          </div>
          <div>
            <dt>Отдача</dt>
            <dd>{quantity(rod.output, 'Вт')}</dd>
          </div>
        </dl>
        <progress
          aria-label={`Заряд кассеты, ${name}`}
          value={rod.charge}
          max={rod.capacity || 1}
        />
      </div>
      <PowerRocker
        label={`Питание кассеты, ${name}`}
        on={!!rod.enabled}
        change={() => onSwitch(rod.id, !rod.enabled)}
      />
    </section>
  );
}

export function BatteryReadings({
  data,
  onSwitch,
}: {
  data: PowerReadings;
  onSwitch: SwitchCassette;
}) {
  return (
    <section className="MMD MMT-screen MMD-batteries" aria-label="Энергоячейки">
      <header className="MMT-sectionHead">
        <h2>Энергоячейки</h2>
        <span>
          Кассеты {data.rods} / {data.rodSlots}
        </span>
      </header>
      <section className="MMD-bank">
        <div>
          <h2>Запас энергии</h2>
          <strong>
            {quantity(data.charge, 'Дж')}{' '}
            <small>/ {quantity(data.capacity, 'Дж')}</small>
          </strong>
        </div>
        <b>{data.capacity ? `${percent(data.charge, data.capacity)}%` : '—'}</b>
        <progress
          aria-label="Суммарный заряд"
          value={data.charge}
          max={data.capacity || 1}
        />
      </section>
      <div className="MMD-bays">
        {Array.from({ length: data.rodSlots }, (_, i) => (
          <BatteryBay
            key={data.cassettes[i]?.id ?? i}
            rod={data.cassettes[i]}
            slot={i + 1}
            onSwitch={onSwitch}
          />
        ))}
      </div>
    </section>
  );
}

function ReactorDiagram({ installed }: { installed: boolean }) {
  return (
    <svg
      viewBox="0 0 280 260"
      className="MMD-reactorDrawing"
      aria-hidden="true"
    >
      <g className="guides" fill="none">
        <path d="M24 56V31h25m182 0h25v25M24 204v25h25m182 0h25v-25" />
        <path d="M140 16v228M9 130h262" strokeDasharray="2 6" />
      </g>
      <g className="socket">
        <path d="M69 56h13v149H69l-8-7V64ZM198 56h13l8 8v134l-8 7h-13Z" />
        <path d="M83 201h114v14H83z M92 215v10h96v-10" />
        {[70, 100, 150, 180].map((y) => (
          <path key={y} d={`M65 ${y}h12m126 0h12`} />
        ))}
      </g>
      {installed && (
        <g className="cartridge">
          <path d="M94 66l10-18h72l10 18v114l-11 17h-70l-11-17Z" />
          <path d="M101 71h78v19h-78z M102 165h76v14h-76z M109 48v-9h62v9" />
          <path d="M105 99h70v57h-70z" />
          {[110, 122, 134, 146, 158].map((x) => (
            <path key={x} d={`M${x} 104h6v47h-6z`} />
          ))}
          <path d="M109 78h27m8 0h13 M112 186h55" />
        </g>
      )}
    </svg>
  );
}

function ReactorMetrics({
  reactor,
  fields,
}: {
  reactor: Reactor;
  fields: ReactorField[];
}) {
  const values: Record<ReactorField, string> = {
    fuel: reactor.fuel,
    fuelAmount: `${fmt.format(reactor.fuelAmount)} / ${reactor.capacity} лист.`,
    fuelTime: `${Math.floor(reactor.fuelTime / 60)} мин ${reactor.fuelTime % 60} с`,
    temperature: `${reactor.temperature} °C`,
    output: quantity(reactor.output, 'Вт'),
  };
  return (
    <dl className="MMD-reactorInfo">
      {fields.map((field) => (
        <div key={field}>
          <dt>{reactorFields[field]}</dt>
          <dd
            className={
              field === 'temperature' &&
              reactor.temperature >= reactor.warningTemp
                ? 'MMT-hotReactor'
                : undefined
            }
          >
            {field === 'temperature' &&
              reactor.temperature >= reactor.warningTemp &&
              'Перегрев · '}
            {values[field]}
          </dd>
        </div>
      ))}
    </dl>
  );
}

export function ReactorReadings({
  reactors,
  selectedId,
  onSelect,
  detailed = false,
}: {
  reactors: Reactor[];
  selectedId: string | undefined;
  onSelect: (id: string) => void;
  detailed?: boolean;
}) {
  const { act } = useBackend();
  const reactor =
    reactors.find((item) => item.id === selectedId) ?? reactors[0];
  return (
    <section
      aria-label="Реактор"
      className={`MMD MMT-screen MMD-reactor${reactor ? '' : ' absent'}${detailed ? ' MMT-reactorPage' : ''}`}
    >
      <header className="MMT-sectionHead">
        <h2>Реактор</h2>
        {reactors.length > 1 ? (
          <div
            role="group"
            aria-label="Выбор реактора"
            className="MMT-reactorKeys"
          >
            {reactors.map((item, i) => (
              <button
                type="button"
                key={item.id}
                aria-pressed={item === reactor}
                onClick={() => onSelect(item.id)}
              >
                {i + 1} · {item.model}
              </button>
            ))}
          </div>
        ) : (
          reactor && <span>{reactor.model}</span>
        )}
      </header>
      <div className="MMD-reactorGrid">
        <div className="MMD-scope">
          <ReactorDiagram installed={!!reactor} />
        </div>
        {!reactor ? (
          <strong className="MMD-noReactor">ОТСУТСТВУЕТ</strong>
        ) : detailed ? (
          <div className="MMD-reactorGroups">
            <section>
              <h3>Топливный контур</h3>
              <ReactorMetrics
                reactor={reactor}
                fields={['fuel', 'fuelAmount', 'fuelTime']}
              />
            </section>
            <section>
              <h3>Параметры реактора</h3>
              <ReactorMetrics
                reactor={reactor}
                fields={['temperature', 'output']}
              />
            </section>
          </div>
        ) : (
          <ReactorMetrics
            reactor={reactor}
            fields={Object.keys(reactorFields) as ReactorField[]}
          />
        )}
      </div>
      {detailed && reactor && (
        <div className="MMT-reactorControls">
          <div className="MMT-intercomChannel">
            <div>
              <strong>Пуск реактора</strong>
              <small>{reactorStartStatus(reactor)}</small>
            </div>
            <PowerRocker
              label="Пуск реактора"
              on={!!reactor.running}
              disabled={!reactor.running && !reactor.canStart}
              change={() =>
                act('reactorRun', {
                  id: reactor.id,
                  enabled: Number(!reactor.running),
                })
              }
            />
          </div>
          <div className="MMT-intercomChannel">
            <div className="MMT-coolantValve">
              <strong>Подача охлаждения</strong>
              <Slider
                key={reactor.id}
                disabled={!reactor.wired}
                minValue={0}
                maxValue={100}
                step={1}
                value={reactor.coolantSetting}
                fillValue={reactor.coolantFlow}
                unit="%"
                color="teal"
                onChange={(_, level) =>
                  act('reactorCoolantFlow', { id: reactor.id, level })
                }
              />
              <small>
                Фактическая подача {fmt.format(reactor.coolantFlow)}%
              </small>
            </div>
            <PowerRocker
              label="Насос охлаждения"
              disabled={!reactor.wired}
              on={!!reactor.cooling}
              change={() =>
                act('reactorCooling', {
                  id: reactor.id,
                  enabled: Number(!reactor.cooling),
                })
              }
            />
          </div>
          <dl className="MMD-reactorInfo MMT-reactorLimits">
            <div>
              <dt>Пиковая выработка</dt>
              <dd>{quantity(reactor.peakOutput, 'Вт')}</dd>
            </div>
            <div>
              <dt>Целостность</dt>
              <dd>
                {reactor.hp} / {reactor.max}
              </dd>
            </div>
            <div>
              <dt>Критическая температура</dt>
              <dd>{reactor.criticalTemp} °C</dd>
            </div>
          </dl>
        </div>
      )}
    </section>
  );
}
