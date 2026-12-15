package com.ickma.newswall

import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.ickma.newswall.ui.NewsWallScreen
import com.pico.spatial.ui.design.PicoTheme
import com.pico.spatial.ui.foundation.dsl.DefaultWindowContainer
import com.pico.spatial.ui.foundation.dsl.SpatialAppScope

fun mainApp(scope: SpatialAppScope) =
    with(scope) {
        DefaultWindowContainer {
            PicoTheme {
                NewsWallScreen(Modifier.windowConstraints(minWidth = 1280.dp, minHeight = 720.dp))
            }
        }
    }
