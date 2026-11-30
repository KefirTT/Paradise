import {
  Button,
  LabeledList,
  NoticeBox,
  Section,
  Stack,
} from 'tgui-core/components';
import { useBackend } from '../backend';
import { Window } from '../layouts';

type Mount = {
  slot: string;
  label: string;
  part?: string;
  stage?: string;
  uid?: string;
  loose?: boolean;
  next?: string;
};

export const MechScaffold = () => {
  const { act, data } = useBackend<{
    body?: string;
    power?: string;
    hardware: { id: string; name: string }[];
    slots: Mount[];
  }>();
  return (
    <Window width={610} height={450}>
      <Window.Content scrollable>
        <Section
          title={data.body || 'Обслуживающие леса'}
          buttons={
            <Button onClick={() => act(data.body ? 'release' : 'load')}>
              {data.body ? 'Снять корпус' : 'Установить корпус рядом'}
            </Button>
          }
        >
          {data.body ? (
            data.power
          ) : (
            <NoticeBox>
              Подведите корпус к лесам или перетащите его на них.
            </NoticeBox>
          )}
        </Section>
        {data.hardware.length > 0 && (
          <Section title="Извлечь из корпуса">
            {data.hardware.map((item) => (
              <Button
                key={item.id}
                onClick={() => act('ejectHardware', { id: item.id })}
              >
                {item.name}
              </Button>
            ))}
          </Section>
        )}
        <Section title="Монтаж">
          <LabeledList>
            {data.slots.map((mount) => (
              <LabeledList.Item key={mount.slot} label={mount.label}>
                {mount.part ? (
                  <Stack vertical>
                    <Stack.Item>
                      {mount.part} · {mount.stage}
                    </Stack.Item>
                    <Stack.Item>
                      {mount.next && (
                        <Button
                          onClick={() =>
                            act('work', { slot: mount.slot, uid: mount.uid })
                          }
                        >
                          {mount.next}
                        </Button>
                      )}
                      {!!mount.loose && (
                        <Button
                          onClick={() =>
                            act('remove', { slot: mount.slot, uid: mount.uid })
                          }
                        >
                          Забрать с лесов
                        </Button>
                      )}
                    </Stack.Item>
                  </Stack>
                ) : (
                  'Свободно'
                )}
              </LabeledList.Item>
            ))}
          </LabeledList>
        </Section>
      </Window.Content>
    </Window>
  );
};
