import { Button, Section, Stack } from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type Cockpit = {
  open: boolean;
  fallen: boolean;
  strafe: boolean;
  canStrafe: boolean;
  canKick: boolean;
  hasMagnets: boolean;
  magnets: boolean;
  hardware: string;
  rails: string[];
  cargo: { id: string; name: string }[];
};

export const ModularMechCockpit = () => {
  const { act, data } = useBackend<Cockpit>();
  return (
    <Window width={430} height={350}>
      <Window.Content scrollable>
        <Section title="Кабина">
          <Stack wrap>
            <Stack.Item>
              <Button onClick={() => act('hatch')}>
                {data.open ? 'Закрыть люк' : 'Открыть люк'}
              </Button>
            </Stack.Item>
            <Stack.Item>
              <Button disabled={!data.open} onClick={() => act('leave')}>
                Выйти
              </Button>
            </Stack.Item>
            {!!data.fallen && (
              <Stack.Item>
                <Button onClick={() => act('stand')}>Подняться</Button>
              </Stack.Item>
            )}
            {!!data.canStrafe && (
              <Stack.Item>
                <Button selected={data.strafe} onClick={() => act('strafe')}>
                  Боковой ход
                </Button>
              </Stack.Item>
            )}
            {!!data.canKick && (
              <Stack.Item>
                <Button disabled={data.fallen} onClick={() => act('kick')}>
                  Ударить преграду впереди
                </Button>
              </Stack.Item>
            )}
            {!!data.hasMagnets && (
              <Stack.Item>
                <Button selected={data.magnets} onClick={() => act('magnets')}>
                  Магнитные подкладки
                </Button>
              </Stack.Item>
            )}
          </Stack>
        </Section>
        <Section title="Контроллеры">
          <Button onClick={() => act('controller', { slot: 'l_arm' })}>
            Левая рука
          </Button>
          <Button onClick={() => act('controller', { slot: 'r_arm' })}>
            Правая рука
          </Button>
        </Section>
        <Section title="Питание и платы">{data.hardware}</Section>
        <Section title="Рельсы">
          {data.rails.map((tool, index) => (
            <Button
              key={index}
              tooltip="Взять или убрать инструмент активным контроллером"
              onClick={() => act('rail', { index: index + 1 })}
            >
              {index + 1} · {tool}
            </Button>
          ))}
        </Section>
        <Section title="Пол кабины">
          {data.cargo.length === 0
            ? 'Пусто'
            : data.cargo.map((item) => (
                <Button
                  key={item.id}
                  onClick={() => act('cargo', { id: item.id })}
                >
                  {item.name}
                </Button>
              ))}
        </Section>
      </Window.Content>
    </Window>
  );
};
