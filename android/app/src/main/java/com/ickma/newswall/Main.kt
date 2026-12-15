package com.ickma.newswall

import com.ickma.newswall.data.WallStore
import com.ickma.newswall.ui.WallStage
import com.pico.spatial.ui.design.PicoTheme
import com.pico.spatial.ui.foundation.dsl.DefaultStage
import com.pico.spatial.ui.foundation.dsl.SpatialAppScope

/** One state for the whole app. */
val store = WallStore()

/** The app opens straight into a 3D space (a Stage): the news is all around the user. No flat window. */
fun mainApp(scope: SpatialAppScope) =
    with(scope) {
        DefaultStage { PicoTheme { WallStage(store) } }
    }
