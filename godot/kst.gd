class_name Kst extends RefCounted
## What day it is. One clock for the whole game: Seoul's, whatever this computer's says, and the island server's as soon as it has been heard (net.gd).
## Three things are told apart (design paper 39): the date on the calendar, which turns at midnight; the island's day, which turns at five in the morning
## and is the same number as in moshi-server/src/ledger.ts; and the sky, which goes round once an hour and changes no date (Net.sky).
const WEEK := ["월", "화", "수", "목", "금", "토", "일"]
static var off := 0. # seconds the server is ahead of this computer
static var ahead := 0 # days, for the checks alone
static var pin := -1. # an instant to pretend it is, for the checks alone
static var lived := -1 # the last day that is written down in your book

static func now() -> float:
	return pin if pin >= 0. else Time.get_unix_time_from_system() + off
## The island's day at an instant.
static func at(t: float) -> int:
	return floori((t + 4. * 3600.) / 86400.)
static func day() -> int:
	var d := at(now())
	# A day already lived does not come a second time: a book kept by the clock of a land further east, or a clock that was a little fast.
	return ahead + (lived if lived == d + 1 else d)
## The number of the date on the wall: from midnight to midnight. Between midnight and five it is one more than the island's day.
static func today() -> int:
	return ahead + floori((now() + 9. * 3600.) / 86400.)
## Date and hour in Seoul.
static func clock(t := now()) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(floori(t) + 9 * 3600)
## The date an island's day is called by: {year, month, day, weekday}; weekday 0 is Monday.
static func date(d := day()) -> Dictionary:
	var o := Time.get_datetime_dict_from_unix_time(d * 86400)
	return {year = o.year, month = o.month, day = o.day, weekday = posmod(o.weekday - 1, 7)}
static func number(year: int, month: int, d: int) -> int:
	return Time.get_unix_time_from_datetime_dict({year = year, month = month, day = d, hour = 0, minute = 0, second = 0}) / 86400
## When that day begins, as an instant: five in the morning.
static func dawn(d: int) -> float:
	return d * 86400. - 4. * 3600.
static func length(year: int, month: int) -> int:
	return number(year + month / 12, month % 12 + 1, 1) - number(year, month, 1)
