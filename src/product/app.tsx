import type { Address } from "viem";
import { TrendingUp } from "lucide-react";
import { QuietChangea6b8Abi, QuietChangea6b8Address } from "../contracts";
import { chain, publicClient } from "../lib/chain";
import { DAY, P, T, day, many, none, same, who, type Act, type Ctx, type Product, type View } from "../studio/kit";

const address = QuietChangea6b8Address[chain.id];
const load = (user: Address, at: bigint) => publicClient.readContract({ address: address!, abi: QuietChangea6b8Abi, functionName: "look", args: [user, at], authorizationList: undefined });
type Data = Awaited<ReturnType<typeof load>>;
const step = (value: number, note: string, ago: number, vouches: number) => ({ value: BigInt(value), note, at: T - BigInt(ago * DAY), vouches: BigInt(vouches) });
const sample: Data = { time: T, pages: 1n, stories: 14n, proven: 5n, vouches: 8n, list: [{ id: 13n, who: P(1), goal: "Grow my braids page", unit: "followers", start: 120n, target: 1000n, at: T - 1900000n, proven: false, vouched: false, steps: [step(180, "Posted every day", 18, 2), step(310, "First reel did numbers", 12, 4), step(520, "Two reposts", 6, 3), step(790, "The braid challenge", 1, 2)] }, { id: 12n, who: P(2), goal: "Finish my first novel", unit: "pages", start: 0n, target: 200n, at: T - 900000n, proven: true, vouched: true, steps: [step(204, "The end", 2, 3)] }] };
const last = (s: Data["list"][number]) => s.steps.length ? s.steps[s.steps.length - 1].value : s.start;
const share = (s: Data["list"][number]) => Math.max(0, Math.min(1, (Number(last(s)) - Number(s.start)) / (Number(s.target) - Number(s.start))));

function Climb({ s }: { s?: Data["list"][number] }) {
  const points = s ? [s.start, ...s.steps.map((x) => x.value)].map(Number) : [2, 3, 5], goal = s ? Number(s.target) : 9, low = Math.min(...points, goal), high = Math.max(...points, goal, low + 1);
  const x = (i: number) => 22 + i / Math.max(1, points.length - 1) * 296, y = (v: number) => 148 - (v - low) / (high - low) * 118;
  return <svg className="climb" viewBox="0 0 340 172" role="img" aria-label={s ? s.goal + ", now at " + last(s) + " " + s.unit : "An empty chart"}><path d={"M0 " + y(goal) + "H340"} stroke="var(--accent)" strokeWidth="2.5" strokeDasharray="7 7" /><text x="4" y={y(goal) + (y(goal) < 24 ? 18 : -7)} fontSize="13" fontWeight="800" fill="var(--accent)">Goal</text><path d={"M" + points.map((v, i) => x(i) + " " + y(v)).join("L") + "L" + x(points.length - 1) + " 172L22 172z"} fill="var(--spark)" opacity={s ? .55 : .25} /><path d={"M" + points.map((v, i) => x(i) + " " + y(v)).join("L")} fill="none" stroke="var(--accent)" strokeWidth="6" strokeLinecap="round" strokeLinejoin="round" opacity={s ? 1 : .3} />{s && points.map((v, i) => <circle key={i} cx={x(i)} cy={y(v)} r={i === points.length - 1 ? 9 : 5} fill={i === points.length - 1 ? "var(--spark)" : "#fff"} stroke="var(--accent)" strokeWidth="4" />)}</svg>;
}

function view({ d, me }: Ctx<Data>): View {
  const mine = d.list.find((s) => same(s.who, me) && !s.proven), s = mine ?? d.list[0], newest = s?.steps[s.steps.length - 1];
  const update = (x: Data["list"][number]): Act => ({ label: "Add an update", done: "Progress saved", method: "update", fields: [{ key: "value", label: "Number now (" + x.unit + ")", kind: "number" }, { key: "note", label: "What did it?", kind: "text", hint: "Posted every day" }], args: (f) => [x.id, f.int("value"), f.text("note")] });
  const begin: Act = { label: "Start a story", done: "Before, saved", method: "begin", fields: [{ key: "goal", label: "What are you changing?", kind: "text", hint: "Grow my braids page" }, { key: "unit", label: "Counted in…", kind: "text", hint: "followers" }, { key: "start", label: "Where you are now", kind: "number", hint: "120" }, { key: "target", label: "Where you want to be", kind: "number", hint: "1000" }], args: (f) => [f.text("goal"), f.text("unit"), f.int("start"), f.int("target")] };
  return {
    scene: <><Climb s={s} /><div className="ends"><div>Before<b>{s ? s.start.toLocaleString() : "0"}</b>{s?.unit ?? "Your start"}</div><div>Now<b>{s ? last(s).toLocaleString() : "?"}</b>{s ? Math.round(share(s) * 100) + "% of the way" : "Your progress"}</div></div></>,
    stats: [["Stories", String(d.stories)], ["Proven", String(d.proven)], ["You vouched", String(d.vouches)]],
    title: !mine ? "Pick your next change" : !newest ? "Before is saved" : share(mine) === 1 ? "You got there" : mine.goal, text: !mine ? "Set your before today. The after is the fun part." : !newest ? "Come back with your first update." : share(mine) === 1 ? many(3n - (newest.vouches > 3n ? 3n : newest.vouches), "more person", "more people") + " vouching makes it proven." : many(newest.vouches, "person has", "people have") + " vouched for your last update.",
    acts: [mine && update(mine), begin],
    list: { title: "Everyone’s stories", empty: "No stories yet.", cards: d.list.map((x) => { const n = x.steps.length, latest = x.steps[n - 1]; return { id: String(x.id), title: x.goal, value: x.start.toLocaleString() + " to " + last(x).toLocaleString(), bar: share(x), tag: x.proven ? "Proven" : latest ? many(latest.vouches, "vouch", "vouches") : "Just started", tone: x.proven ? "good" as const : undefined, note: who(x.who, me) + (latest ? ": “" + latest.note + "”" : ""), acts: [same(x.who, me) && !x.proven && x.id !== mine?.id && update(x), n > 0 && !x.vouched && !x.proven && !same(x.who, me) && { label: "I’ve seen it", done: "Vouched", method: "vouch", say: "Only vouch for what you’ve really seen.", args: () => [x.id, BigInt(n - 1)] }] }; }) },
  };
}

export const product: Product<Data> = { address, abi: QuietChangea6b8Abi, icon: TrendingUp, load, sample, view,
  layout: [["then",["words"]],["now",["picture","scene","next","extra"]],["later",["stats","list","how"]]],
  how: [
  "Pick something you can count, like followers, pages or kilos.",
  "Set where you are now and where you want to be.",
  "Add an update whenever the number changes. Old ones stay, so nobody can rewrite the story.",
  "People who’ve seen it can vouch for an update.",
  "Reach your number with three people vouching and it’s marked proven."
] };
