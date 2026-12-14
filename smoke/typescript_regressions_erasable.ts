export const MULTILINE = 'first line\nsecond line';

export const CONTROLS = 'tab\tcr\rnul\u0000ls\u2028';

export const QUOTES = 'it\'s C:\\temp';

export interface Config {
    // Most tokens.
    capacity: bigint;

    /**
     * Display
     * name.
     */
    label: string;
}

export const Decision = {
    ALLOW: 'allow',
    DENY: 'it\'s\ndenied',
} as const;
export type Decision = (typeof Decision)[keyof typeof Decision];
