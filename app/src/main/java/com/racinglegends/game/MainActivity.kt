package com.racinglegends.game

import android.app.Activity
import android.os.Bundle
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.view.MotionEvent
import android.view.View
import kotlin.random.Random

class MainActivity : Activity() {
    @Suppress("DEPRECATION")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = Color.rgb(8, 13, 24)
        window.navigationBarColor = Color.rgb(8, 13, 24)
        window.decorView.systemUiVisibility = (View.SYSTEM_UI_FLAG_FULLSCREEN
            or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION
            or View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
            or View.SYSTEM_UI_FLAG_LAYOUT_STABLE)
        setContentView(RacingView(this))
    }
}

private class RacingView(context: android.content.Context) : View(context) {
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private val road = RectF()
    private var mode = 0 // 0 menu, 1 racing, 2 crashed
    private var lane = 1
    private var score = 0
    private var best = context.getSharedPreferences("racing", 0).getInt("best", 0)
    private var speed = 8f
    private var spawn = 0
    private var dashOffset = 0f
    private var lastTime = 0L
    private var boostUntil = 0L
    private val traffic = mutableListOf<TrafficCar>()
    private val laneColors = intArrayOf(Color.rgb(255, 185, 55), Color.rgb(55, 190, 255), Color.rgb(235, 75, 85))

    private data class TrafficCar(var lane: Int, var y: Float, val color: Int)

    override fun onDraw(c: Canvas) {
        super.onDraw(c)
        val w = width.toFloat()
        val h = height.toFloat()
        if (w <= 0f || h <= 0f) return
        drawWorld(c, w, h)
        when (mode) {
            0 -> drawOverlay(c, w, h, "RACING LEGENDS", "TAP TO START", "Dodge traffic • Build your high score")
            2 -> drawOverlay(c, w, h, "CRASH!", "TAP TO RACE AGAIN", "Score: $score   •   Best: $best")
            else -> {
                updateGame(w, h)
                drawHud(c, w, h)
                drawControls(c, w, h)
                postInvalidateDelayed(16)
            }
        }
    }

    private fun drawWorld(c: Canvas, w: Float, h: Float) {
        c.drawColor(Color.rgb(17, 85, 62))
        p.color = Color.rgb(25, 105, 72)
        c.drawRect(0f, 0f, w, h, p)
        road.set(w * .13f, 0f, w * .87f, h)
        p.color = Color.rgb(42, 46, 55)
        c.drawRoundRect(road, 8f, 8f, p)
        p.color = Color.rgb(225, 225, 218)
        p.strokeWidth = w * .012f
        c.drawLine(road.left + 5, 0f, road.left + 5, h, p)
        c.drawLine(road.right - 5, 0f, road.right - 5, h, p)
        p.color = Color.rgb(220, 220, 205)
        p.strokeWidth = w * .009f
        val laneW = road.width() / 3f
        for (i in 1..2) {
            val x = road.left + laneW * i
            var y = -80f + dashOffset
            while (y < h) {
                c.drawLine(x, y, x, y + h * .075f, p)
                y += h * .16f
            }
        }
        // roadside scenery
        p.color = Color.rgb(16, 65, 48)
        for (i in 0..7) {
            val y = (i * h / 7f + dashOffset * .6f) % (h + 50f) - 25f
            drawTree(c, w * .055f, y, w * .035f)
            drawTree(c, w * .945f, y + h / 2f, w * .035f)
        }
        if (mode == 1) {
            for (car in traffic) drawCar(c, laneCenter(car.lane, w), car.y, w * .12f, h * .105f, car.color, false)
            drawCar(c, laneCenter(lane, w), h * .78f, w * .14f, h * .12f, laneColors[1], true)
        }
    }

    private fun drawTree(c: Canvas, x: Float, y: Float, r: Float) {
        p.color = Color.rgb(95, 61, 38)
        c.drawRect(x - r * .13f, y, x + r * .13f, y + r, p)
        p.color = Color.rgb(31, 145, 75)
        c.drawCircle(x, y - r * .1f, r, p)
    }

    private fun laneCenter(l: Int, w: Float): Float = w * .13f + (w * .74f / 3f) * (l + .5f)

    private fun drawCar(c: Canvas, x: Float, y: Float, cw: Float, ch: Float, color: Int, player: Boolean) {
        val r = RectF(x - cw / 2, y - ch / 2, x + cw / 2, y + ch / 2)
        p.color = Color.rgb(12, 14, 18)
        c.drawRoundRect(RectF(r.left - cw * .08f, r.top + ch * .16f, r.right + cw * .08f, r.bottom - ch * .12f), cw * .18f, cw * .18f, p)
        p.color = color
        c.drawRoundRect(r, cw * .22f, cw * .22f, p)
        p.color = if (player) Color.rgb(185, 225, 245) else Color.rgb(40, 52, 68)
        c.drawRoundRect(RectF(r.left + cw * .18f, r.top + ch * .22f, r.right - cw * .18f, r.top + ch * .53f), cw * .12f, cw * .12f, p)
        p.color = Color.rgb(255, 245, 205)
        c.drawRoundRect(RectF(r.left + cw * .12f, r.top + ch * .06f, r.left + cw * .28f, r.top + ch * .13f), 4f, 4f, p)
        c.drawRoundRect(RectF(r.right - cw * .28f, r.top + ch * .06f, r.right - cw * .12f, r.top + ch * .13f), 4f, 4f, p)
        if (player) {
            p.color = Color.WHITE
            p.textSize = cw * .12f
            p.textAlign = Paint.Align.CENTER
            c.drawText("YOU", x, y + ch * .39f, p)
        }
    }

    private fun updateGame(w: Float, h: Float) {
        val now = System.currentTimeMillis()
        if (lastTime == 0L) lastTime = now
        val dt = ((now - lastTime).coerceAtMost(40L)).toFloat() / 16f
        lastTime = now
        val boosted = now < boostUntil
        val actualSpeed = speed * if (boosted) 1.8f else 1f
        dashOffset = (dashOffset + actualSpeed * dt * 2.2f) % (h * .16f)
        spawn += (actualSpeed * dt).toInt().coerceAtLeast(1)
        if (spawn > 48) {
            spawn = 0
            val l = Random.nextInt(0, 3)
            traffic.add(TrafficCar(l, -h * .12f, intArrayOf(Color.RED, Color.YELLOW, Color.MAGENTA, Color.CYAN, Color.LTGRAY).random()))
        }
        val iterator = traffic.iterator()
        while (iterator.hasNext()) {
            val car = iterator.next()
            car.y += actualSpeed * dt * 2.0f
            if (car.y > h + h * .12f) {
                iterator.remove()
                score += 10
                speed = (speed + .035f).coerceAtMost(19f)
            } else if (car.lane == lane && kotlin.math.abs(car.y - h * .78f) < h * .085f) {
                mode = 2
                if (score > best) {
                    best = score
                    context.getSharedPreferences("racing", 0).edit().putInt("best", best).apply()
                }
                return
            }
        }
        invalidate()
    }

    private fun drawHud(c: Canvas, w: Float, h: Float) {
        p.color = Color.argb(190, 7, 13, 25)
        c.drawRoundRect(RectF(w * .05f, h * .035f, w * .95f, h * .12f), 24f, 24f, p)
        p.color = Color.WHITE
        p.textSize = w * .055f
        p.textAlign = Paint.Align.LEFT
        c.drawText("SCORE  $score", w * .09f, h * .09f, p)
        p.textAlign = Paint.Align.RIGHT
        c.drawText("BEST  $best", w * .91f, h * .09f, p)
        if (System.currentTimeMillis() < boostUntil) {
            p.color = Color.CYAN
            p.textAlign = Paint.Align.CENTER
            c.drawText("NITRO BOOST!", w / 2f, h * .17f, p)
        }
    }

    private fun drawControls(c: Canvas, w: Float, h: Float) {
        p.color = Color.argb(150, 5, 10, 20)
        c.drawCircle(w * .22f, h * .91f, w * .105f, p)
        c.drawCircle(w * .78f, h * .91f, w * .105f, p)
        p.color = Color.WHITE
        p.textAlign = Paint.Align.CENTER
        p.textSize = w * .11f
        c.drawText("‹", w * .22f, h * .95f, p)
        c.drawText("›", w * .78f, h * .95f, p)
        p.color = Color.argb(175, 10, 60, 95)
        c.drawCircle(w * .5f, h * .91f, w * .075f, p)
        p.color = Color.WHITE
        p.textSize = w * .035f
        c.drawText("NITRO", w * .5f, h * .92f, p)
    }

    private fun drawOverlay(c: Canvas, w: Float, h: Float, title: String, action: String, sub: String) {
        p.color = Color.argb(205, 5, 10, 20)
        c.drawRect(0f, 0f, w, h, p)
        p.textAlign = Paint.Align.CENTER
        p.color = Color.rgb(75, 205, 255)
        p.textSize = w * .105f
        p.typeface = android.graphics.Typeface.create("sans-serif-black", 1)
        c.drawText(title, w / 2f, h * .39f, p)
        p.color = Color.WHITE
        p.textSize = w * .055f
        c.drawText(action, w / 2f, h * .51f, p)
        p.color = Color.LTGRAY
        p.textSize = w * .038f
        c.drawText(sub, w / 2f, h * .57f, p)
        p.color = Color.rgb(255, 190, 65)
        p.textSize = w * .035f
        c.drawText("STEER: TAP LEFT / RIGHT   •   BOOST: CENTER", w / 2f, h * .68f, p)
    }

    override fun onTouchEvent(event: MotionEvent): Boolean {
        if (event.action == MotionEvent.ACTION_DOWN) {
            when (mode) {
                0, 2 -> {
                    mode = 1
                    lane = 1
                    score = 0
                    speed = 8f
                    spawn = 0
                    traffic.clear()
                    lastTime = 0L
                    boostUntil = 0L
                    invalidate()
                }
                1 -> {
                    when {
                        event.y > height * .82f && event.x < width * .39f -> lane = (lane - 1).coerceAtLeast(0)
                        event.y > height * .82f && event.x > width * .61f -> lane = (lane + 1).coerceAtMost(2)
                        event.y > height * .82f -> boostUntil = System.currentTimeMillis() + 1800L
                        event.x < width * .35f -> lane = (lane - 1).coerceAtLeast(0)
                        event.x > width * .65f -> lane = (lane + 1).coerceAtMost(2)
                        else -> boostUntil = System.currentTimeMillis() + 1800L
                    }
                    invalidate()
                }
            }
            return true
        }
        return true
    }
}
