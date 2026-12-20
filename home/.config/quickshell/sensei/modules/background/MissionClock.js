// One illustrative run, synchronized by the machines' wall clocks.
const legs = [
    { name: "launch", start: 0, duration: 15000, end: 1 },
    { name: "gate", start: 15000, duration: 23000, end: .47 },
    { name: "target", start: 38000, duration: 18500, end: 1 },
    { name: "surface", start: 56500, duration: 21500, end: 1 }
];

function state(now, portable) {
    if (portable) {
        const progress = (now % 29000) / 29000;
        return { name: "gate", phase: progress, progress: progress, index: 1, cycle: progress };
    }
    const elapsed = now % 78000;
    const index = legs.findIndex(leg => elapsed < leg.start + leg.duration);
    const leg = legs[index];
    const progress = (elapsed - leg.start) / leg.duration;
    return { name: leg.name, phase: leg.end * progress, progress: progress, index: index,
             cycle: elapsed / 78000 };
}

function sample(path, phase) {
    if (!path?.length) return [];
    const at = Math.max(0, Math.min(1, phase)) * (path.length - 1);
    const lower = path[Math.floor(at)];
    const upper = path[Math.ceil(at)];
    return lower.map((value, column) => value + (upper[column] - value) * (at % 1));
}
