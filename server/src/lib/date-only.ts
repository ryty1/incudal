/**
 * 日期工具：把「本地日期」转成 Prisma 能正确落到 date 列的值。
 *
 * 背景（踩过的坑）：数据库连接强制 UTC（DATABASE_URL 里 timezone=UTC），
 * 而 `new Date(y, m, d)` 在东八区表示的是「本地 00:00」，序列化成 ISO 就是
 * 前一天 16:00Z，Postgres 转 date 时截断成前一天 —— 日流量统计整体提前一天。
 *
 * 正确写法是取本地日期的年月日，再用 Date.UTC 构造 00:00Z，
 * 这样 ISO 是 `YYYY-MM-DDT00:00:00.000Z`，落到 date 列才是当天。
 */
export function toDateOnly(input: Date = new Date()): Date {
    return new Date(Date.UTC(input.getFullYear(), input.getMonth(), input.getDate()))
}
