import {
  BatteryReadings,
  type Control,
  fmt,
  type PowerReadings,
  PowerRocker,
  quantity,
  type SwitchId,
  switchTypes,
} from './PowerStatus';

const loadIds = ['neural', 'drive', 'manipulators', 'other'] as const;
type LoadId = (typeof loadIds)[number];
export type MeterData = {
  samples: number[];
  generationSamples: number[];
  loads: Record<LoadId, { watts: number; joules: number; samples: number[] }>;
  switches: Control[];
};

const loadName = (id: LoadId) =>
  id === 'other' ? 'Прочие нагрузки' : switchTypes[id][0];

function plotPoints(series: number[], peak: number) {
  return series.map(
    (watts, index) =>
      `${((index + 0.5) * 600) / series.length},${47 - (44 * watts) / peak}`,
  );
}

function CircuitBands({
  loads,
  peak,
}: {
  loads: MeterData['loads'];
  peak: number;
}) {
  let lower: number[] = Array(loads.neural.samples.length).fill(0);
  return loadIds.map((id) => {
    const samples = loads[id].samples;
    if (!samples.some((watts) => watts > 0)) return null;
    const upper = samples.map((watts, i) => lower[i] + watts);
    const points = [
      ...plotPoints(upper, peak),
      ...plotPoints(lower, peak).reverse(),
    ];
    lower = upper;
    return (
      <polygon
        className="MMT-band"
        key={id}
        data-circuit={id}
        points={points.join(' ')}
      >
        <title>{loadName(id)}</title>
      </polygon>
    );
  });
}

export function LoadHistory({
  samples,
  generation,
  loads,
}: {
  samples: number[];
  generation: number[];
  loads?: MeterData['loads'];
}) {
  const peak = Math.max(
    4,
    Math.ceil(Math.max(0, ...samples, ...generation) / 4) * 4,
  );
  const trace = (series: number[]) => `M${plotPoints(series, peak).join(' L')}`;
  const draw = trace(samples);
  const ticks = (
    <>
      <span>{fmt.format(peak)}</span>
      <span>{fmt.format(peak / 2)}</span>
      <span>0</span>
    </>
  );
  return (
    <section className="MMT-screen MMT-history">
      <header className="MMT-sectionHead">
        <h2>Мощность за 60 секунд</h2>
        <span>Вт</span>
      </header>
      <div className="MMT-legend">
        <span>
          Потребление энергии <b>{quantity(samples.at(-1) ?? 0, 'Вт')}</b>
        </span>
        <span className="generation">
          Выработка энергии <b>{quantity(generation.at(-1) ?? 0, 'Вт')}</b>
        </span>
      </div>
      <div className="MMT-plot">
        <div className="scale" aria-hidden="true">
          {ticks}
        </div>
        <svg
          viewBox="0 0 600 50"
          preserveAspectRatio="none"
          role="img"
          aria-label={`Потребление и выработка за последние 60 секунд, шкала до ${peak} Вт`}
        >
          <g className="grid">
            {[3, 25, 47].map((n) => (
              <path key={n} d={`M0 ${n}h600`} />
            ))}
            {[0, 100, 200, 300, 400, 500, 600].map((n) => (
              <path key={n} d={`M${n} 0v50`} />
            ))}
          </g>
          {samples.length > 0 && (
            <>
              {loads ? (
                <CircuitBands loads={loads} peak={peak} />
              ) : (
                <path
                  className="area"
                  d={`${draw} L${600 - 300 / samples.length},47 H${300 / samples.length}Z`}
                />
              )}
              <path className="trace" d={draw} />
            </>
          )}
          {generation.length > 0 && (
            <path className="trace generation" d={trace(generation)} />
          )}
        </svg>
        <div className="scale generation" aria-hidden="true">
          {ticks}
        </div>
        <div className="time">
          <span>−60 с</span>
          <span>−30 с</span>
          <span>Сейчас</span>
        </div>
      </div>
    </section>
  );
}

export function EnergyPanel({
  data,
  onSwitch,
  onCassette,
}: {
  data: PowerReadings & MeterData;
  onSwitch: (id: SwitchId, enabled: boolean) => void;
  onCassette: (id: string, enabled: boolean) => void;
}) {
  const connectedCharge = data.cassettes.reduce(
    (sum, rod) => sum + (rod.enabled ? rod.charge : 0),
    0,
  );
  const total = Object.values(data.loads).reduce(
    (sum, load) => sum + load.joules,
    0,
  );
  const linkOn = data.switches.find((control) => control.id === 'neural')?.on;
  return (
    <div className="MMT-energy">
      <section className="MMT-summary MMT-screen" aria-label="Энергобаланс">
        <dl>
          <div>
            <dt>Доступный запас</dt>
            <dd>{quantity(connectedCharge, 'Дж')}</dd>
          </div>
          <div>
            <dt>Расход за минуту</dt>
            <dd>{quantity(total, 'Дж')}</dd>
          </div>
          <div>
            <dt>Средняя нагрузка</dt>
            <dd>{quantity(total / 60, 'Вт')}</dd>
          </div>
          <div>
            <dt>Пик за минуту</dt>
            <dd>{quantity(Math.max(0, ...data.samples), 'Вт')}</dd>
          </div>
        </dl>
      </section>
      <section className="MMD MMT-screen MMT-consumers">
        <header className="MMT-sectionHead">
          <h2>Потребители</h2>
        </header>
        <table>
          <thead>
            <tr>
              <th scope="col">Контур</th>
              <th scope="col">Сейчас</th>
              <th scope="col">Питание</th>
            </tr>
          </thead>
          <tbody>
            {loadIds.map((id) => {
              const load = data.loads[id];
              if (id === 'other' && !load.joules) return null;
              const name = loadName(id);
              const control = data.switches.find((entry) => entry.id === id);
              const state = !control
                ? ''
                : !control.available
                  ? 'Недоступно'
                  : !control.on
                    ? 'Отключено'
                    : !linkOn
                      ? 'Ожидание связи'
                      : 'Подключено';
              return (
                <tr key={id} data-circuit={id}>
                  <th scope="row">
                    <strong>{name}</strong>
                    <small>{state}</small>
                  </th>
                  <td>{quantity(load.watts, 'Вт')}</td>
                  <td>
                    {control && (
                      <PowerRocker
                        label={`Питание: ${name}`}
                        on={!!control.on}
                        disabled={!control.available}
                        change={() => onSwitch(control.id, !control.on)}
                      />
                    )}
                  </td>
                </tr>
              );
            })}
          </tbody>
          <tfoot>
            <tr>
              <th scope="row">Итого</th>
              <td>{quantity(data.samples.at(-1) ?? 0, 'Вт')}</td>
              <td />
            </tr>
          </tfoot>
        </table>
      </section>
      <LoadHistory
        samples={data.samples}
        generation={data.generationSamples}
        loads={data.loads}
      />
      <BatteryReadings data={data} onSwitch={onCassette} />
    </div>
  );
}
