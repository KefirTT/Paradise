import { useState } from 'react';
import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';
import {
  EnergyPanel,
  LoadHistory,
  type MeterData,
} from './ModularMechTerminal/Energy';
import {
  BatteryReadings,
  type Control,
  type PowerReadings,
  PowerRocker,
  quantity,
  ReactorReadings,
  type SwitchId,
  switchTypes,
} from './ModularMechTerminal/PowerStatus';
import { type Scan, Telemetry } from './ModularMechTerminal/Telemetry';

type TerminalData = PowerReadings &
  MeterData & {
    model: string;
    parts: Scan;
    fallen: BooleanLike;
    neural: BooleanLike;
    hatchOpen: BooleanLike;
    hatchMoving: BooleanLike;
    loudspeaker: BooleanLike;
    cabinSpeaker: BooleanLike;
    commsPowered: BooleanLike;
  };
const intercom = {
  loudspeaker: ['Внешний громкоговоритель', 'Голос пилота наружу'],
  cabinSpeaker: ['Динамик кабины', 'Речь снаружи в кабину'],
} as const;
function Switchboard({
  switches,
  hatchMoving,
  change,
}: {
  switches: Control[];
  hatchMoving: boolean;
  change: (id: SwitchId, enabled: boolean) => void;
}) {
  return (
    <section className="MMT-switchboard">
      <header className="MMT-sectionHead">
        <h2>Пульт коммутации</h2>
        <span>I — вниз · O — вверх</span>
      </header>
      <div className="MMT-switchGrid">
        {switches.map((control) => {
          const [name, description] = switchTypes[control.id];
          const state =
            control.id === 'hatch'
              ? hatchMoving
                ? 'В движении'
                : control.on
                  ? 'Открыт'
                  : 'Закрыт'
              : control.on
                ? 'Включено'
                : 'Выключено';
          return (
            <button
              className="MMT-switch"
              type="button"
              key={control.id}
              role="switch"
              aria-label={name}
              aria-checked={!!control.on}
              disabled={!control.available}
              onClick={() => change(control.id, !control.on)}
            >
              <strong>{name}</strong>
              <small>{description}</small>
              <span className="toggle-well" aria-hidden="true">
                <i className="mark high">O</i>
                <i className="mark low">I</i>
                <i className="nut" />
                <i className="stem">
                  <i />
                </i>
              </span>
              <span className="toggle-state">
                <i />
                {state}
              </span>
              <span className="toggle-availability">
                {!control.available &&
                  !(control.id === 'hatch' && hatchMoving) &&
                  'Недоступно'}
              </span>
            </button>
          );
        })}
      </div>
    </section>
  );
}

export function ModularMechTerminal() {
  const { data, act } = useBackend<TerminalData>();
  const [tab, setTab] = useState<
    'status' | 'energy' | 'reactor' | 'switches' | 'utilities'
  >('status');
  const [reactorId, setReactorId] = useState<string>();
  const reactorPanel = {
    reactors: data.reactors,
    selectedId: reactorId,
    onSelect: setReactorId,
  };
  const switchCassette = (id: string, enabled: boolean) =>
    act('cassette', { id, enabled: Number(enabled) });
  const switchSystem = (id: SwitchId, enabled: boolean) =>
    act(id, { enabled: Number(enabled) });
  const percentage = data.capacity
    ? Math.round((data.charge / data.capacity) * 100)
    : 0;
  return (
    <Window width={1100} height={720} theme="modular-mech">
      <Window.Content fitted scrollable className="MMT">
        <div className="MMT-frame">
          <header className="MMT-mast">
            <div className="MMT-model">
              <i aria-hidden="true" />
              <div>
                <h1>{data.parts.chest.series.toUpperCase()}</h1>
                <small>{data.model} корпус</small>
              </div>
            </div>
            <div
              className="MMT-battery"
              title={`${quantity(data.charge, 'Дж')} / ${quantity(data.capacity, 'Дж')}`}
            >
              <span>Заряд кассет</span>
              <b>{percentage}%</b>
              <progress
                aria-label="Заряд кассет"
                max="100"
                value={percentage}
              />
            </div>
            <div className="MMT-ejectMount">
              <button
                className="MMT-ejectKey"
                type="button"
                disabled={!!data.hatchMoving}
                title={
                  data.hatchMoving
                    ? 'Люк в движении'
                    : 'Открыть люк и покинуть мех'
                }
                onClick={() => act('eject')}
              >
                <span aria-hidden="true" /> EJECT
              </button>
            </div>
          </header>
          <nav className="MMT-tabs" aria-label="Разделы терминала">
            <button
              type="button"
              aria-pressed={tab === 'status'}
              onClick={() => setTab('status')}
            >
              Статус
            </button>
            <button
              type="button"
              aria-pressed={tab === 'energy'}
              onClick={() => setTab('energy')}
            >
              Энергия
            </button>
            <button
              type="button"
              aria-pressed={tab === 'reactor'}
              onClick={() => setTab('reactor')}
            >
              Реактор
            </button>
            <button
              type="button"
              aria-pressed={tab === 'switches'}
              onClick={() => setTab('switches')}
            >
              Переключаемое
            </button>
            <button
              type="button"
              aria-pressed={tab === 'utilities'}
              onClick={() => setTab('utilities')}
            >
              Утилиты
            </button>
            <span className={data.neural ? 'online' : ''}>
              ● {data.neural ? 'Связь активна' : 'Связь отключена'}
            </span>
          </nav>
        </div>
        <div className="MMT-status" hidden={tab !== 'status'}>
          <div className="MMT-statusColumn">
            <Telemetry parts={data.parts} hatchOpen={!!data.hatchOpen} />
            <ReactorReadings {...reactorPanel} />
          </div>
          <div className="MMT-statusColumn">
            <BatteryReadings data={data} onSwitch={switchCassette} />
            <LoadHistory
              samples={data.samples}
              generation={data.generationSamples}
            />
          </div>
        </div>
        {tab === 'energy' && (
          <EnergyPanel
            data={data}
            onSwitch={switchSystem}
            onCassette={switchCassette}
          />
        )}
        {tab === 'reactor' && <ReactorReadings {...reactorPanel} detailed />}
        {tab === 'switches' && (
          <Switchboard
            switches={data.switches}
            hatchMoving={!!data.hatchMoving}
            change={switchSystem}
          />
        )}
        {tab === 'utilities' && (
          <section className="MMD MMT-screen MMT-intercom" aria-label="Утилиты">
            <header className="MMT-sectionHead">
              <h2>Внешняя связь</h2>
              <span>
                {data.hatchOpen
                  ? 'Люк открыт'
                  : data.commsPowered
                    ? 'Питание есть'
                    : 'Нет питания'}
              </span>
            </header>
            <div className="MMT-intercomGrid">
              {(Object.keys(intercom) as (keyof typeof intercom)[]).map(
                (id) => {
                  const [name, direction] = intercom[id];
                  return (
                    <div className="MMT-intercomChannel" key={id}>
                      <div>
                        <strong>{name}</strong>
                        <small>{direction}</small>
                      </div>
                      <span>{data[id] ? 'Вкл.' : 'Выкл.'}</span>
                      <PowerRocker
                        label={name}
                        on={!!data[id]}
                        change={() => act(id, { enabled: Number(!data[id]) })}
                      />
                    </div>
                  );
                },
              )}
            </div>
          </section>
        )}
      </Window.Content>
    </Window>
  );
}
