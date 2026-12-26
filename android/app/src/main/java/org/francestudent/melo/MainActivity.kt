package org.francestudent.melo

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.annotation.DrawableRes
import androidx.annotation.StringRes
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import org.francestudent.melo.playback.PlayerViewModel
import org.francestudent.melo.ui.FullPlayer
import org.francestudent.melo.ui.LibraryScreen
import org.francestudent.melo.ui.LibraryViewModel
import org.francestudent.melo.ui.MeloTheme
import org.francestudent.melo.ui.MiniPlayer
import org.francestudent.melo.ui.SearchScreen
import org.francestudent.melo.ui.SearchViewModel

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        setContent { MeloTheme { MeloApp() } }
    }
}

private enum class Tab(@DrawableRes val icon: Int, @StringRes val label: Int) {
    Search(R.drawable.ic_search, R.string.search),
    Library(R.drawable.ic_library, R.string.library),
}

@Composable
private fun MeloApp(
    player: PlayerViewModel = viewModel(),
    search: SearchViewModel = viewModel(),
    library: LibraryViewModel = viewModel(),
) {
    val state by player.state.collectAsStateWithLifecycle()
    var tab by rememberSaveable { mutableStateOf(Tab.Search) }
    var isPlayerOpen by rememberSaveable { mutableStateOf(false) }
    val showsPlayer = isPlayerOpen && state.track != null
    val tabStates = rememberSaveableStateHolder()

    Surface(color = MaterialTheme.colorScheme.background) {
        Box {
            Column(Modifier.safeDrawingPadding()) {
                Box(Modifier.weight(1f)) {
                    tabStates.SaveableStateProvider(tab.name) {
                        when (tab) {
                            Tab.Search -> SearchScreen(search, player, library, state.track?.id)
                            Tab.Library -> LibraryScreen(library, player, state.track?.id)
                        }
                    }
                }
                MiniPlayer(state, player, onOpen = { isPlayerOpen = true })
                NavigationBar(windowInsets = WindowInsets(0, 0, 0, 0)) {
                    for (item in Tab.entries) {
                        NavigationBarItem(
                            selected = tab == item,
                            onClick = { tab = item },
                            icon = { Icon(painterResource(item.icon), null) },
                            label = { Text(stringResource(item.label)) },
                        )
                    }
                }
            }
            AnimatedVisibility(
                visible = showsPlayer,
                enter = slideInVertically { it },
                exit = slideOutVertically { it },
            ) {
                FullPlayer(state, player, library, onClose = { isPlayerOpen = false })
            }
        }
    }
    BackHandler(enabled = showsPlayer) { isPlayerOpen = false }
}
