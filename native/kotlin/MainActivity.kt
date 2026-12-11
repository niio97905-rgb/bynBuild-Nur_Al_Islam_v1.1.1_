package com.nurislam.nur_islam

import android.content.Context
import android.hardware.GeomagneticField
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.view.Surface
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

class MainActivity : AudioServiceActivity(), SensorEventListener, EventChannel.StreamHandler {
    private var sink: EventChannel.EventSink? = null
    private val sensors by lazy { getSystemService(Context.SENSOR_SERVICE) as SensorManager }
    private var gravity: FloatArray? = null
    private var magnetic: FloatArray? = null
    private var x = 0.0
    private var y = 0.0
    private var started = false
    private var accuracy = SensorManager.SENSOR_STATUS_ACCURACY_HIGH
    private var lastSent = 0L

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        EventChannel(messenger, "nur/compass").setStreamHandler(this)
        MethodChannel(messenger, "nur/timezone").setMethodCallHandler { call, result ->
            if (call.method == "getTimeZoneId") result.success(java.util.TimeZone.getDefault().id)
            else result.notImplemented()
        }
        MethodChannel(messenger, "nur/geo").setMethodCallHandler { call, result ->
            if (call.method == "declination") {
                val lat = call.argument<Double>("lat") ?: 0.0
                val lon = call.argument<Double>("lon") ?: 0.0
                val field = GeomagneticField(lat.toFloat(), lon.toFloat(), 0f, System.currentTimeMillis())
                result.success(field.declination.toDouble())
            } else if (call.method == "updateWidget") {
                PrayerWidget.refreshAll(applicationContext)
                result.success(true)
            } else {
                result.notImplemented()
            }
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
        start()
    }

    override fun onCancel(arguments: Any?) {
        sensors.unregisterListener(this)
        sink = null
    }

    override fun onResume() {
        super.onResume()
        if (sink != null) start()
    }

    override fun onPause() {
        sensors.unregisterListener(this)
        super.onPause()
    }

    private fun start() {
        sensors.unregisterListener(this)
        started = false
        gravity = null
        magnetic = null
        val rotation = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        val acc = sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val mag = sensors.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (mag == null || (rotation == null && acc == null)) {
            sink?.error("NO_SENSOR", "No compass sensor", null)
            return
        }
        if (rotation != null) {
            sensors.registerListener(this, rotation, SensorManager.SENSOR_DELAY_UI)
        } else {
            sensors.registerListener(this, acc, SensorManager.SENSOR_DELAY_UI)
        }
        // يُسجَّل دائمًا لمعرفة دقة المغناطيسية
        sensors.registerListener(this, mag, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onSensorChanged(event: SensorEvent) {
        val matrix = FloatArray(9)
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR ->
                SensorManager.getRotationMatrixFromVector(matrix, event.values.copyOf(minOf(event.values.size, 4)))
            Sensor.TYPE_ACCELEROMETER, Sensor.TYPE_MAGNETIC_FIELD -> {
                if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
                    gravity = event.values.clone()
                } else {
                    magnetic = event.values.clone()
                }
                val g = gravity ?: return
                val m = magnetic ?: return
                if (!SensorManager.getRotationMatrix(matrix, null, g, m)) return
            }
            else -> return
        }

        @Suppress("DEPRECATION")
        val screen = windowManager.defaultDisplay.rotation
        val axes = when (screen) {
            Surface.ROTATION_90 -> Pair(SensorManager.AXIS_Y, SensorManager.AXIS_MINUS_X)
            Surface.ROTATION_180 -> Pair(SensorManager.AXIS_MINUS_X, SensorManager.AXIS_MINUS_Y)
            Surface.ROTATION_270 -> Pair(SensorManager.AXIS_MINUS_Y, SensorManager.AXIS_X)
            else -> Pair(SensorManager.AXIS_X, SensorManager.AXIS_Y)
        }
        val adjusted = FloatArray(9)
        SensorManager.remapCoordinateSystem(matrix, axes.first, axes.second, adjusted)
        val azimuth = SensorManager.getOrientation(adjusted, FloatArray(3))[0].toDouble()

        // تنعيم القراءة دون قفزة عند 0/360
        val k = if (started) 0.2 else 1.0
        x += k * (cos(azimuth) - x)
        y += k * (sin(azimuth) - y)
        started = true

        val now = System.currentTimeMillis()
        if (now - lastSent < 60) return
        lastSent = now
        val heading = (Math.toDegrees(atan2(y, x)) + 360) % 360
        sink?.success(listOf(heading, accuracy))
    }

    override fun onAccuracyChanged(sensor: Sensor?, value: Int) {
        if (sensor?.type == Sensor.TYPE_MAGNETIC_FIELD) accuracy = value
    }
}
