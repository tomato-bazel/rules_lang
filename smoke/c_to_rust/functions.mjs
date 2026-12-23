// Only the functions of the program, for a comparison with functions.rs.golden.
import fs from "node:fs";

export function lower({ units, reader, inputs }) {
  const { functions, failures } = reader.lowerProgram(units, { library: reader.library });
  if (failures.length) throw new Error(JSON.stringify(failures));
  return [fs.readFileSync(inputs.head, "utf8") + functions.map(({ code }) => code + "\n").join("\n")];
}
