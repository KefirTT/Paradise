import type { BooleanLike } from 'tgui-core/react';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type Module = {
  id: string;
  name: string;
  sprite: string;
  wired: BooleanLike;
  hp: number;
  max: number;
};
type Socket = {
  label: string;
  slot: string;
  uid?: string;
  name?: string;
  sprite?: string;
  mount?: string;
  staged?: BooleanLike;
  open?: BooleanLike;
  armor?: number;
  maxArmor?: number;
  hp?: number;
  max?: number;
  modules?: Module[];
};
type Scaffold = {
  body: string | null;
  slots: Socket[];
  failed: BooleanLike;
  tool: string | null;
  canService: BooleanLike;
};

export const MechScaffold = () => {
  const { act, data } = useBackend<Scaffold>();
  const disabled = !data.body || !!data.failed || !data.canService;
  const work = (socket: Socket, module?: string) =>
    act('work', {
      body: data.body,
      slot: socket.slot,
      uid: socket.uid,
      module,
    });
  return (
    <Window width={760} height={620} theme="modular-mech">
      <Window.Content scrollable className="MechScaffold">
        <header className="scaffold-toolbar">
          <h1>Монтажная схема</h1>
          <button
            type="button"
            onClick={() =>
              act(data.body ? 'release' : 'load', { body: data.body })
            }
          >
            {data.body ? 'Снять корпус' : 'Установить корпус'}
          </button>
        </header>
        <div className="scaffold-hand">
          {data.failed
            ? 'Каркас разрушен. Ремонт невозможен.'
            : !data.body
              ? 'Подведите корпус к лесам.'
              : !data.canService
                ? 'Подойдите к лесам для работы.'
                : data.tool
                  ? `Активный инструмент · ${data.tool}`
                  : 'Активная рука свободна'}
        </div>
        <section className="scaffold-grid" aria-label="Детали меха">
          {data.slots.map((slot) => (
            <article
              key={slot.slot}
              className={`scaffold-socket ${slot.uid ? 'fitted' : 'empty'}`}
              style={{ gridArea: slot.slot }}
            >
              <button
                type="button"
                className="scaffold-part"
                disabled={
                  disabled && !(data.canService && slot.staged && !data.tool)
                }
                onClick={() => work(slot)}
                title={slot.name || slot.label}
              >
                <span className="scaffold-part-icon">
                  {slot.sprite ? (
                    <img src={slot.sprite} alt="" />
                  ) : (
                    <span>＋</span>
                  )}
                </span>
                <span>
                  <strong>{slot.label}</strong>
                  <small>{slot.mount || 'Пустой слот'}</small>
                </span>
              </button>
              {slot.uid && (
                <>
                  <div className="scaffold-readings">
                    <span>
                      Каркас{' '}
                      <b>
                        {slot.hp}/{slot.max}
                      </b>
                    </span>
                    <span>
                      Броня{' '}
                      <b>
                        {slot.armor}/{slot.maxArmor}
                      </b>
                    </span>
                    <em>
                      {!slot.armor
                        ? 'Панель утрачена'
                        : slot.open
                          ? 'Панель открыта'
                          : 'Панель закрыта'}
                    </em>
                  </div>
                  <div className="scaffold-modules">
                    {slot.modules?.map((mod) => (
                      <button
                        type="button"
                        key={mod.id}
                        disabled={disabled}
                        className={mod.wired ? '' : 'disconnected'}
                        title={`${mod.name} · ${mod.hp}/${mod.max} HP · ${mod.wired ? 'подключён' : 'отсоединён'}`}
                        aria-label={`${slot.label} — ${mod.name}`}
                        onClick={() => work(slot, mod.id)}
                      >
                        <img src={mod.sprite} alt="" />
                      </button>
                    ))}
                  </div>
                </>
              )}
            </article>
          ))}
        </section>
        <details className="scaffold-guide">
          <summary>Инструменты и обслуживание</summary>
          <p>
            Нажимайте на деталь или её модуль инструментом из активной руки.
            Пустой слот принимает соответствующую конечность.
          </p>
          <p>
            Ключ закрепляет или освобождает отключённую деталь. Отвёртка
            открывает и закрывает панель. Кабель подключает узел, кусачки
            отключают. Лом извлекает отключённый съёмный модуль. Свободная рука
            забирает деталь с лесов.
          </p>
          <p>
            Кабель восстанавливает 10 HP каркаса или модуля. Сварка
            восстанавливает 20 HP панели. Для утраченной панели нужны 4 листа
            пластали и отвёртка. Дополнительную бронеплиту можно только
            заменить.
          </p>
        </details>
      </Window.Content>
    </Window>
  );
};
