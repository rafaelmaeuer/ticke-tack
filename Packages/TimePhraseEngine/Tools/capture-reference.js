/*
 * Dev-time capture of the original word clock's phrases as golden test fixtures.
 *
 * Runs under the JavaScriptCore helper shipped with macOS (it is not on PATH):
 *
 *   /System/Library/Frameworks/JavaScriptCore.framework/Versions/A/Helpers/jsc \
 *       Packages/TimePhraseEngine/Tools/capture-reference.js -- <path to main_deN.js> <variant id> \
 *       > Packages/TimePhraseEngine/Tests/TimePhraseEngineTests/Fixtures/<variant id>.json
 *
 * Variant files: de = main_de1.js, de2 = main_de2.js, ... de7 = main_de7.js (never the _V1 copies).
 * The original files are only read here; the fixtures hold the observed output, not the source.
 * The output is deterministic, so rerunning the script yields byte-identical fixtures.
 */

const FIRST_DRAW_STEPS = 60
const SECOND_DRAWS = [0.25, 0.75]
const MINUTES_PER_DAY = 24 * 60
const FORCING_OFFSET_MINUTES = 30
const PRINT_WIDTH = 100
const INDENT = '    '
const PHRASE_MARKUP = /<span class="whiteImpactBackground">([\s\S]*)<\/span> <\/span>$/
const HTML_WHITESPACE = /[ \t\n\f\r]+/g
const HTML_TAG = /<[^>]*>/g

const [sourcePath, variantId] = arguments
if (!sourcePath || !variantId) {
    throw new Error('usage: jsc capture-reference.js -- <path to main_deN.js> <variant id>')
}

const RealDate = Date
const capture = {
    minuteOfDay: 0,
    randomQueue: [],
    redrawCallback: null,
    phraseMarkup: null,
    phraseWrites: 0,
}

function formatMinute(minuteOfDay) {
    const pad = value => String(value).padStart(2, '0')
    return `${pad(Math.floor(minuteOfDay / 60))}:${pad(minuteOfDay % 60)}`
}

function createElement() {
    let html = ''
    return {
        style: {},
        className: '',
        appendChild() {},
        play() {},
        get innerHTML() {
            return html
        },
        set innerHTML(value) {
            html = value
            if (value.includes('whiteImpactBackground')) {
                capture.phraseMarkup = value
                capture.phraseWrites += 1
            }
        },
    }
}

function installStubs() {
    const elements = {}
    globalThis.document = {
        cookie: '',
        body: createElement(),
        createElement,
        getElementById(id) {
            elements[id] = elements[id] || createElement()
            return elements[id]
        },
    }
    globalThis.setInterval = callback => {
        capture.redrawCallback = callback
        return 1
    }
    // The original only reads hours and minutes; 2024-01-01 has no DST change in common zones.
    globalThis.Date = function ControlledDate() {
        const hour = Math.floor(capture.minuteOfDay / 60)
        return new RealDate(2024, 0, 1, hour, capture.minuteOfDay % 60, 0, 0)
    }
    Math.random = () => (capture.randomQueue.length > 0 ? capture.randomQueue.shift() : 0)
}

function extractPhrase(markup) {
    const match = PHRASE_MARKUP.exec(markup)
    if (!match) {
        throw new Error(`unexpected phrase markup: ${markup}`)
    }
    return match[1].replace(HTML_TAG, '').replace(HTML_WHITESPACE, ' ').trim()
}

function redrawAt(minuteOfDay, randomValues) {
    capture.minuteOfDay = minuteOfDay
    capture.randomQueue = randomValues.slice()
    capture.redrawCallback()
}

function capturePhrases(minuteOfDay) {
    const forcingMinute = (minuteOfDay + FORCING_OFFSET_MINUTES) % MINUTES_PER_DAY
    const phrases = new Set()
    for (let step = 0; step < FIRST_DRAW_STEPS; step += 1) {
        for (const secondDraw of SECOND_DRAWS) {
            // A different fuzzy time first, so that the original's isStale() forces a redraw.
            redrawAt(forcingMinute, [])
            const writesBefore = capture.phraseWrites
            redrawAt(minuteOfDay, [(step + 0.5) / FIRST_DRAW_STEPS, secondDraw])
            if (capture.phraseWrites === writesBefore) {
                throw new Error(`no redraw at ${formatMinute(minuteOfDay)}`)
            }
            const phrase = extractPhrase(capture.phraseMarkup)
            if (phrase === '') {
                throw new Error(`empty phrase at ${formatMinute(minuteOfDay)}`)
            }
            phrases.add(phrase)
        }
    }
    return [...phrases].sort()
}

// Emits the same layout as Prettier with the repository's .prettierrc, so the fixtures pass its check.
function renderFixture(variant, phrasesByMinute) {
    const entries = Object.keys(phrasesByMinute).map((minute, index, minutes) => {
        const prefix = `${INDENT}${INDENT}${JSON.stringify(minute)}: `
        const separator = index < minutes.length - 1 ? ',' : ''
        const values = phrasesByMinute[minute].map(phrase => JSON.stringify(phrase))
        const inline = `${prefix}[${values.join(', ')}]${separator}`
        if (inline.length <= PRINT_WIDTH) {
            return inline
        }
        const items = values.map(value => `${INDENT}${INDENT}${INDENT}${value}`).join(',\n')
        return `${prefix}[\n${items}\n${INDENT}${INDENT}]${separator}`
    })
    return [
        '{',
        `${INDENT}"variant": ${JSON.stringify(variant)},`,
        `${INDENT}"phrases": {`,
        ...entries,
        `${INDENT}}`,
        '}',
    ].join('\n')
}

installStubs()
;(0, eval)(read(sourcePath))
if (typeof capture.redrawCallback !== 'function') {
    throw new Error('the original did not register its redraw timer')
}

const phrasesByMinute = {}
for (let minuteOfDay = 0; minuteOfDay < MINUTES_PER_DAY; minuteOfDay += 1) {
    phrasesByMinute[formatMinute(minuteOfDay)] = capturePhrases(minuteOfDay)
}
print(renderFixture(variantId, phrasesByMinute))
