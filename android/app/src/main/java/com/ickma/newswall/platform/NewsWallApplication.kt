package com.ickma.newswall.platform

import android.app.Application
import com.ickma.newswall.mainApp
import com.pico.spatial.ui.foundation.dsl.launch

class NewsWallApplication : Application() {
    override fun onCreate() {
        super.onCreate()
        launch(::mainApp)
    }
}
