import type { Reading, Zone } from './Telemetry';

function Arm({ part }: { part?: Reading | null }) {
  const heavy = part?.series === 'heavy' || part?.series === 'combat';
  return (
    <>
      <path
        d={
          heavy
            ? 'M101 59H131L146 77 135 98 103 90 96 79Z'
            : 'M108 64H132L143 78 134 98 106 89 101 79Z'
        }
      />
      <path d="M104 94L132 104 125 132 106 143 96 131Z" />
      <path
        className="etch"
        d="M108 70h20l8 9 M108 75h12 M103 125l7-23 14 5 M107 131l10-6"
      />
      {part?.specialized ? (
        <path d="M106 141l12-6-1 16-17 13-7-2 12-16Z" />
      ) : (
        <path d="M104 139l9 4-4 10-8 3-5-6 3-8 2 7 4-1Z" />
      )}
    </>
  );
}

function Leg({ series }: { series?: string }) {
  if (series === 'tracks')
    return (
      <>
        <path d="M140 143h28l-3 19 5 6-3 43-7 7h-34l-5-8 7-45 7-7Z" />
        <path
          className="etch"
          d="M138 167h20l-4 38h-21Z M129 173l8 2m-10 6 8 2m-10 7 8 2m-9 6 8 2m-9 6 8 2 M139 211h14"
        />
      </>
    );
  if (series === 'spiderlegs')
    return (
      <>
        <path d="M151 142h18l-5 19-12 8-21-2-22 35-9 5 4-13 20-39 25 2Z" />
        <path d="M157 159l6 8-18 15-6 26-10 8 2-14 6-29Z" />
        <path className="etch" d="M149 161l-21 1-17 32 M144 180l-7 25" />
      </>
    );
  return (
    <>
      <path
        d={
          series === 'heavy'
            ? 'M143 142h28l-2 25-10 11-25-6Z'
            : 'M148 142h23l-3 23-10 12-19-6Z'
        }
      />
      <path d="M139 175l19 5-4 24-9 7-17-3 4-23Z" />
      <path d="M131 205l21 1 4 10-4 4h-37v-5Z" />
      <path
        className="etch"
        d="M147 152l13 1-2 11 M138 183l11 3-4 13 M122 216h24"
      />
    </>
  );
}

export function ChassisShape({
  zone,
  part,
  dome,
  hatchOpen,
}: {
  zone: Zone;
  part?: Reading | null;
  dome: boolean;
  hatchOpen: boolean;
}) {
  if (zone === 'head')
    return (
      <>
        <path d="M157 35l8-12h24l9 12-6 16h-31Z" />
        <path className="visor" d="M163 33h27l-2 7h-22Z" />
        <path className="etch" d="M167 46h17" />
      </>
    );
  if (zone === 'chest')
    return (
      <>
        <path
          d={
            dome
              ? 'M129 95Q126 37 176 32Q226 37 223 95l-9 26-20 20h-36l-20-20Z'
              : 'M146 55h60l14 20-3 33-17 26h-48l-17-26-3-33Z'
          }
        />
        <path d="M151 133h50l-9 14h-32Z" />
        <path
          className="etch"
          d="M141 83l8 3 6 27 8 9h26l8-9 6-27 8-3 M154 61h44 M165 139h22"
        />
        {hatchOpen ? (
          <>
            <path className="well" d="M157 78h38l-2 32-9 8h-16l-9-8Z" />
            <path
              className="etch"
              d="M156 77l6-11h28l6 11 M166 106v-9l4-5h12l4 5v9"
            />
          </>
        ) : (
          <>
            <path d="M157 77h38l-3 34h-32Z" />
            <path className="etch" d="M164 84h24m-24 6h24m-23 6h22m-22 6h22" />
          </>
        )}
        {dome && <path className="visor" d="M147 54q28-19 58 0l2 6h-62Z" />}
      </>
    );
  const arm = zone === 'l_arm' || zone === 'r_arm';
  return (
    <g
      transform={
        zone.startsWith('l_') ? 'translate(352 0) scale(-1 1)' : undefined
      }
    >
      {arm ? <Arm part={part} /> : <Leg series={part?.series} />}
    </g>
  );
}
