// JSON schema of the explanation the app shows. The iOS model (Tegami/Models/Explanation.swift)
// decodes exactly these keys: change both together.

const str = { type: "string" } as const;
const nullableStr = { type: ["string", "null"] } as const;

export const explanationSchema = {
  type: "object",
  additionalProperties: false,
  required: [
    "readable", "is_official", "sender", "doc_type", "title_ja", "category", "urgency", "summary",
    "deadline", "amounts", "steps", "bring_items", "contact", "if_ignored", "key_terms",
    "counter_phrase", "full_translation", "uncertain", "confidence", "form_fields",
  ],
  properties: {
    readable: { type: "boolean", description: "False if the photo is too blurry, cut off or not a letter." },
    is_official: { type: "boolean", description: "Looks like it comes from a public office, utility, employer, school or company." },
    sender: {
      type: "object",
      additionalProperties: false,
      required: ["name", "name_ja"],
      properties: { name: str, name_ja: str },
    },
    doc_type: { type: "string", description: "Short plain title in the target language, at most 6 words, e.g. 'Resident tax bill, 1st installment'." },
    title_ja: str,
    category: {
      type: "string",
      enum: [
        "resident_tax", "income_tax", "health_insurance", "pension", "immigration", "my_number",
        "city_office", "school_childcare", "medical", "utility", "housing", "employment", "bank_card",
        "court_police", "delivery", "advertising", "other",
      ],
    },
    urgency: {
      type: "string",
      enum: ["pay", "act", "reply", "keep", "info", "suspicious"],
      description:
        "pay: money must be paid. act: a visit, form or procedure is required. reply: send something back. " +
        "keep: keep this document (certificate, card, receipt). info: nothing to do. suspicious: signs of a scam.",
    },
    summary: { type: "string", description: "At most 2 short sentences (about 30 words): what this is and the one thing the reader must do. No dates or amounts here: they are shown separately." },
    deadline: {
      type: "object",
      additionalProperties: false,
      required: ["date", "what"],
      properties: {
        date: { type: ["string", "null"], description: "YYYY-MM-DD, Gregorian. Convert Reiwa dates (令和8年 = 2026)." },
        what: nullableStr,
      },
    },
    amounts: {
      type: "array",
      items: {
        type: "object",
        additionalProperties: false,
        required: ["label", "yen", "due"],
        properties: {
          label: str,
          yen: { type: "integer" },
          due: { type: ["string", "null"], description: "YYYY-MM-DD or null" },
        },
      },
    },
    steps: {
      type: "array",
      description: "Ordered, concrete steps, at most 4, most important first. Empty if nothing to do.",
      items: {
        type: "object",
        additionalProperties: false,
        required: ["title", "detail"],
        properties: {
          title: { type: "string", description: "The action in 2-6 words, e.g. 'Pay at a convenience store'." },
          detail: { type: "string", description: "One sentence: where, what to take, or how." },
        },
      },
    },
    bring_items: { type: "array", items: str },
    contact: {
      type: "object",
      additionalProperties: false,
      required: ["office", "office_ja", "phone", "address_ja", "hours"],
      properties: { office: nullableStr, office_ja: nullableStr, phone: nullableStr, address_ja: nullableStr, hours: nullableStr },
    },
    if_ignored: { type: ["string", "null"], description: "What happens if the reader does nothing, only if the letter says so." },
    key_terms: {
      type: "array",
      description: "3-8 Japanese terms from the letter worth knowing.",
      items: {
        type: "object",
        additionalProperties: false,
        required: ["ja", "reading", "meaning"],
        properties: { ja: str, reading: str, meaning: str },
      },
    },
    counter_phrase: {
      type: "object",
      additionalProperties: false,
      required: ["ja", "reading", "meaning"],
      description: "One polite Japanese sentence the reader can show at the office counter or say on the phone about this letter.",
      properties: { ja: str, reading: str, meaning: str },
    },
    full_translation: { type: "string", description: "Faithful translation of the whole letter into the target language." },
    uncertain: { type: "array", items: str, description: "Parts that could not be read or are ambiguous." },
    confidence: { type: "string", enum: ["high", "medium", "low"] },
    form_fields: {
      type: "array",
      description:
        "Only if the photo includes a form the reader must fill in and send back or hand in (申請書, 届, 回答書, 調査票): " +
        "one item per box, in the order they appear. Empty for letters without a form.",
      items: {
        type: "object",
        additionalProperties: false,
        required: ["box_ja", "meaning", "what_to_write", "example"],
        properties: {
          box_ja: { type: "string", description: "The box label exactly as printed, e.g. 氏名 or 生年月日." },
          meaning: { type: "string", description: "What the box asks for, in the target language." },
          what_to_write: {
            type: "string",
            description: "How to fill it in, in the target language: script (katakana, kanji, romaji), date format (Reiwa or Western), " +
              "what to tick, whether to stamp (印) or sign. Say if the box is for office use only (記入不要).",
          },
          example: { type: ["string", "null"], description: "A filled-in example in Japanese if useful, e.g. 令和8年4月1日 or グエン バン アン." },
        },
      },
    },
  },
} as const;
