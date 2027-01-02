import { describe, expect, it } from "vitest";
import { AJUSTES, traslado } from "./ajustes";

describe("trayectos del repartidor", () => {
  it("10 min dentro del mismo pueblo, también en Xàbia", () => {
    expect(traslado(AJUSTES, "denia", "denia")).toBe(10);
    expect(traslado(AJUSTES, "xabia", "xabia")).toBe(10);
  });
  it("20 min entre pueblos", () => {
    expect(traslado(AJUSTES, "ondara", "gata-de-gorgos")).toBe(20);
  });
  it("30 min desde o hacia Xàbia (Xavi, 2-1-2027)", () => {
    expect(traslado(AJUSTES, "xabia", "denia")).toBe(30);
    expect(traslado(AJUSTES, "el-verger", "xabia")).toBe(30);
  });
});
