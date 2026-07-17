/**
 *
 * @param stringToFormat format string
 * @param formattingArguments 매개변수
 * @returns {string}
 * @example StdUtil.format('Hi this is {0}', 'util'); // Hi this is util
 */
const format = (stringToFormat, ...formattingArguments) => {
    if (typeof stringToFormat !== 'string') throw new Error('\'stringToFormat\' must be a String');
    return stringToFormat.replace(/{(\d+)}/gm, (match, index) =>
        (formattingArguments[index] === undefined ? '' : `${formattingArguments[index]}`));
}

export {
		format,
}