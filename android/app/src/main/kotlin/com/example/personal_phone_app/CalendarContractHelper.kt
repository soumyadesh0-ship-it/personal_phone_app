package com.example.personal_phone_app

import android.Manifest
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.provider.CalendarContract
import java.util.TimeZone

/**
 * Native Android CalendarContract integration (no OAuth).
 *
 * Uses runtime READ_CALENDAR / WRITE_CALENDAR permissions.
 * Only writes "[Block] <task>" events when explicitly called after user confirmation.
 */
object CalendarContractHelper {
    const val CHANNEL_NAME = "personal_phone_app/calendar"

    fun hasPermissions(context: Context): Boolean {
        val read = context.checkSelfPermission(Manifest.permission.READ_CALENDAR) ==
            PackageManager.PERMISSION_GRANTED
        val write = context.checkSelfPermission(Manifest.permission.WRITE_CALENDAR) ==
            PackageManager.PERMISSION_GRANTED
        return read && write
    }

    fun listCalendars(context: Context): List<Map<String, Any?>> {
        if (!hasPermissions(context)) return emptyList()
        val results = mutableListOf<Map<String, Any?>>()
        val projection = arrayOf(
            CalendarContract.Calendars._ID,
            CalendarContract.Calendars.CALENDAR_DISPLAY_NAME,
            CalendarContract.Calendars.ACCOUNT_NAME,
            CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL,
        )
        val cursor = context.contentResolver.query(
            CalendarContract.Calendars.CONTENT_URI,
            projection,
            "${CalendarContract.Calendars.VISIBLE} = 1",
            null,
            null,
        )
        cursor?.use {
            while (it.moveToNext()) {
                val access = it.getInt(3)
                val writable = access >= CalendarContract.Calendars.CAL_ACCESS_CONTRIBUTOR
                results.add(
                    mapOf(
                        "id" to it.getLong(0).toString(),
                        "name" to (it.getString(1) ?: "Calendar"),
                        "account" to (it.getString(2) ?: ""),
                        "writable" to writable,
                    ),
                )
            }
        }
        return results
    }

    fun readEvents(context: Context, startMs: Long, endMs: Long): List<Map<String, Any?>> {
        if (!hasPermissions(context)) return emptyList()
        val results = mutableListOf<Map<String, Any?>>()
        val projection = arrayOf(
            CalendarContract.Instances.EVENT_ID,
            CalendarContract.Instances.TITLE,
            CalendarContract.Instances.BEGIN,
            CalendarContract.Instances.END,
            CalendarContract.Instances.CALENDAR_ID,
        )
        val builder = CalendarContract.Instances.CONTENT_URI.buildUpon()
        android.content.ContentUris.appendId(builder, startMs)
        android.content.ContentUris.appendId(builder, endMs)
        val cursor = context.contentResolver.query(
            builder.build(),
            projection,
            null,
            null,
            "${CalendarContract.Instances.BEGIN} ASC",
        )
        cursor?.use {
            while (it.moveToNext()) {
                results.add(
                    mapOf(
                        "id" to it.getLong(0).toString(),
                        "title" to (it.getString(1) ?: "(Untitled)"),
                        "startMs" to it.getLong(2),
                        "endMs" to it.getLong(3),
                        "calendarId" to it.getLong(4).toString(),
                    ),
                )
            }
        }
        return results
    }

    fun insertBlockEvent(
        context: Context,
        calendarId: Long,
        taskTitle: String,
        startMs: Long,
        endMs: Long,
        description: String,
    ): String? {
        if (!hasPermissions(context)) return null
        val safeTitle = if (taskTitle.startsWith("[Block] ")) taskTitle else "[Block] $taskTitle"
        val values = ContentValues().apply {
            put(CalendarContract.Events.CALENDAR_ID, calendarId)
            put(CalendarContract.Events.TITLE, safeTitle)
            put(CalendarContract.Events.DESCRIPTION, description)
            put(CalendarContract.Events.DTSTART, startMs)
            put(CalendarContract.Events.DTEND, endMs)
            put(CalendarContract.Events.EVENT_TIMEZONE, TimeZone.getDefault().id)
        }
        val uri = context.contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
        return uri?.lastPathSegment
    }
}
