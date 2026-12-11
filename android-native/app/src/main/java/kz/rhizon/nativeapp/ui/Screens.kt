@file:OptIn(androidx.compose.material3.ExperimentalMaterial3Api::class)
package kz.rhizon.nativeapp.ui

import android.content.Intent
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.BackHandler
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.*
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalWindowInfo
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import coil.compose.AsyncImage
import kz.rhizon.nativeapp.RhizonApplication
import kz.rhizon.nativeapp.data.*
import kotlinx.coroutines.launch
import java.io.File
import java.time.*
import java.time.format.DateTimeFormatter

enum class Destination(val title: String, val icon: ImageVector) {
    Home("Главная", Icons.Outlined.Home), History("Измерения", Icons.Outlined.Timeline), Camera("Камера", Icons.Outlined.PhotoCamera),
    Analysis("ИИ-анализ", Icons.Outlined.Biotech), Assistant("ИИ-ассистент", Icons.AutoMirrored.Outlined.Chat),
    Devices("Приборы", Icons.Outlined.Router), Settings("Настройки", Icons.Outlined.Settings)
}
private val timeFormat = DateTimeFormatter.ofPattern("dd.MM.yyyy · HH:mm:ss")
fun stamp(value: Long?) = value?.let { Instant.ofEpochMilli(it).atZone(ZoneId.systemDefault()).format(timeFormat) } ?: "Ещё нет данных"
fun percentage(value: Double?) = value?.let { "%.0f %%".format(it) } ?: "—"

@Composable fun RhizonApp(model: RhizonViewModel, onPermissions: () -> Unit) {
    val state by model.state.collectAsStateWithLifecycle()
    val wifi by model.wifi.collectAsStateWithLifecycle()
    val rows by model.measurements.collectAsStateWithLifecycle()
    var destination by rememberSaveable { mutableStateOf(Destination.Home) }
    var selectedId by rememberSaveable { mutableStateOf<String?>(null) }
    val scope = rememberCoroutineScope()
    val drawer = rememberDrawerState(DrawerValue.Closed)
    val snackbar = remember { SnackbarHostState() }
    BackHandler(enabled = selectedId != null || destination != Destination.Home) { if(selectedId != null) selectedId = null else destination = Destination.Home }
    val context = LocalContext.current
    val expanded = with(LocalDensity.current) { LocalWindowInfo.current.containerSize.width.toDp() >= 600.dp }
    val app = context.applicationContext as RhizonApplication
    val export = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/zip")) { uri ->
        if (uri != null) scope.launch {
            try {
                context.contentResolver.openOutputStream(uri)?.let { ExportRepository.write(app.repository.dao.all(), it) } ?: error("Не удалось открыть файл")
                snackbar.showSnackbar("Экспорт сохранён: CSV и фотографии")
            } catch (e: Exception) { snackbar.showSnackbar("Не удалось экспортировать: ${e.message}") }
        }
    }
    LaunchedEffect(model) { model.messages.collect { snackbar.showSnackbar(it) } }
    ModalNavigationDrawer(drawerState = drawer, drawerContent = {
        ModalDrawerSheet(drawerContainerColor = Ink, modifier = Modifier.testTag("drawer")) {
            Spacer(Modifier.height(24.dp)); Text("RHIZON", Modifier.padding(24.dp), style = MaterialTheme.typography.headlineSmall, color = Mint)
            Destination.entries.forEach { item -> NavigationDrawerItem(
                label = { Text(item.title) }, selected = destination == item, icon = { Icon(item.icon, null) },
                onClick = { destination = item; selectedId = null; scope.launch { drawer.close() } }, modifier = Modifier.padding(horizontal = 12.dp)) }
            Spacer(Modifier.weight(1f)); Text("Две платы. Одна история корня.", Modifier.padding(24.dp), color = Quiet)
        }
    }) {
        Scaffold(containerColor = Ink, snackbarHost = { SnackbarHost(snackbar) }, topBar = {
            TopAppBar(title = { Text(if(selectedId == null) "RHIZON" else "Измерение", fontWeight = FontWeight.Bold, color = Mint) },
                navigationIcon = { IconButton(onClick = { if (selectedId != null) selectedId = null else scope.launch { drawer.open() } }) {
                    Icon(if(selectedId != null) Icons.AutoMirrored.Outlined.ArrowBack else Icons.Outlined.Menu, if(selectedId != null) "Назад" else "Все разделы")
                } }, actions = { IconButton(onClick = { destination = Destination.Devices; selectedId = null }) { Icon(Icons.Outlined.Wifi, "Подключение приборов", tint = if(wifi.available) Mint else Quiet) } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = Ink))
        }, bottomBar = {
            if(!expanded) NavigationBar(containerColor = Ink) {
                listOf(Destination.Home, Destination.History, Destination.Camera, Destination.Devices).forEach { item -> NavigationBarItem(
                    selected = destination == item && selectedId == null, onClick = { destination = item; selectedId = null },
                    icon = { Icon(item.icon, null) }, label = { Text(if(item == Destination.History) "История" else item.title) }) }
            }
        }) { padding ->
            Row(Modifier.padding(padding).fillMaxSize()) {
            if(expanded) NavigationRail(containerColor = Ink, modifier = Modifier.fillMaxHeight()) {
                Destination.entries.forEach { item -> NavigationRailItem(selected = destination == item && selectedId == null,
                    onClick = { destination = item; selectedId = null }, icon = { Icon(item.icon,null) }, label = { Text(item.title) }) }
            }
            Box(Modifier.weight(1f).fillMaxHeight().background(Brush.verticalGradient(listOf(Ink, Color(0xFF0D202B)))), contentAlignment = Alignment.TopCenter) {
                val selected = rows.firstOrNull { it.id == selectedId }
                if (selectedId != null && selected != null) {
                    MeasurementDetails(selected, state.busy, model::retryPhoto, model::annotate, onDelete = { model.delete(selected.id); selectedId = null })
                } else when (destination) {
                    Destination.Home -> HomeScreen(state, wifi.available, rows, model::capture, onNavigate = { destination = it }, onOpen = { selectedId = it })
                    Destination.Devices -> DevicesScreen(state, wifi.message, wifi.available, model::connect, model::checkCamera, onPermissions)
                    Destination.Camera -> CameraScreen(state, wifi.available, rows, model::capture, model::checkCamera) { destination = Destination.History }
                    Destination.History -> HistoryScreen(rows, { selectedId = it }, onExport = { export.launch("RHIZON-measurements.zip") })
                    Destination.Analysis -> AnalysisScreen()
                    Destination.Assistant -> AssistantScreen()
                    Destination.Settings -> SettingsScreen(rows.size, onPermissions, onExport = { export.launch("RHIZON-measurements.zip") })
                }
            }
            }
        }
    }
}

@Composable private fun Page(title: String, subtitle: String? = null, content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.widthIn(max = 760.dp).fillMaxSize().verticalScroll(rememberScrollState()).imePadding().padding(horizontal = 20.dp).padding(top = 12.dp, bottom = 28.dp), verticalArrangement = Arrangement.spacedBy(20.dp)) {
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(title, style = MaterialTheme.typography.headlineLarge)
            subtitle?.let { Text(it, style = MaterialTheme.typography.bodyMedium, color = Quiet) }
        }
        content()
    }
}
@Composable private fun InstrumentPanel(content: @Composable ColumnScope.() -> Unit) {
    Surface(shape = RoundedCornerShape(20.dp), color = Panel.copy(alpha = .92f), modifier = Modifier.fillMaxWidth()) {
        Column(Modifier.padding(20.dp), verticalArrangement = Arrangement.spacedBy(14.dp), content = content)
    }
}
@Composable private fun StatusLine(label: String, value: String, online: Boolean? = null) {
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.Top) {
        Text(label, Modifier.weight(1f), color = Quiet, style = MaterialTheme.typography.bodyMedium)
        Text(value, Modifier.weight(1f), color = when(online) { true -> Mint; false -> Coral; null -> Paper }, style = MaterialTheme.typography.bodyMedium)
    }
}
@Composable private fun Action(label: String, icon: ImageVector, enabled: Boolean = true, onClick: () -> Unit) {
    Button(onClick = onClick, enabled = enabled, modifier = Modifier.fillMaxWidth().heightIn(min = 54.dp), shape = RoundedCornerShape(14.dp)) {
        Icon(icon, null, Modifier.size(20.dp)); Spacer(Modifier.width(10.dp)); Text(label)
    }
}
@Composable private fun Photo(model: Any?, modifier: Modifier = Modifier, description: String = "Снимок корня") {
    Surface(shape = RoundedCornerShape(18.dp), color = Color(0xFF0A1821), modifier = modifier.fillMaxWidth()) {
        if (model != null) AsyncImage(model = model, contentDescription = description, modifier = Modifier.fillMaxWidth().aspectRatio(1.4f), contentScale = ContentScale.Fit)
        else Column(Modifier.fillMaxWidth().heightIn(min = 184.dp).padding(24.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
            Icon(Icons.Outlined.PhotoCamera, null, Modifier.size(36.dp), tint = Quiet)
            Spacer(Modifier.height(14.dp)); Text("Снимков пока нет", style = MaterialTheme.typography.titleMedium)
            Spacer(Modifier.height(6.dp)); Text("Подключите RHIZON-CAM и сделайте первое измерение", color = Quiet, style = MaterialTheme.typography.bodyMedium)
        }
    }
}
@Composable private fun Notice(text: String, error: Boolean = false) {
    Surface(color = if(error) Color(0xFF382A28) else Panel, shape = RoundedCornerShape(12.dp)) {
        Text(text, Modifier.fillMaxWidth().padding(14.dp), color = if(error) Color(0xFFFFC6B5) else Quiet, style = MaterialTheme.typography.bodyMedium)
    }
}
@Composable private fun HomeScreen(state: DeviceUi, wifi: Boolean, rows: List<Measurement>, capture: () -> Unit, onNavigate: (Destination) -> Unit, onOpen: (String) -> Unit) {
    val latest = rows.firstOrNull()
    Page("Welcome back\nto RHIZON", "Наблюдайте корень. Сохраняйте изменения.") {
        InstrumentPanel {
            StatusLine("DevKit", when { !state.sensorConnected -> "Не подключён"; state.active == true -> "Измеряет"; else -> "Неактивен" }, state.sensorConnected && state.active == true)
            StatusLine("Камера", when(state.cameraConnected) { true -> "JPEG получен"; false -> "Нет ответа"; null -> "Не проверена" }, state.cameraConnected)
            StatusLine("Обновление", stamp(state.sensorUpdatedAt))
            if (state.active == false) Text("Прибор неактивен. Включите физический выключатель для новых измерений.", color = Coral)
        }
        if (!wifi) TextButton(onClick = { onNavigate(Destination.Devices) }) { Icon(Icons.Outlined.WifiOff,null); Spacer(Modifier.width(8.dp)); Text("Подключить RHIZON-CAM") }
        Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
            Text("Последний снимок", style = MaterialTheme.typography.titleMedium)
            Text("${rows.size} измерений", color = Quiet, style = MaterialTheme.typography.bodyMedium)
        }
        Photo(latest?.photoPath?.let(::File))
        if(latest != null) {
            Text(stamp(latest.createdAt), color = Quiet)
            if(latest.photoPath == null) Notice(if(latest.photoState == "pending") "Получаем фото…" else "Фото недоступно. Показания сохранены.")
        }
        InstrumentPanel {
            StatusLine("Относительная влажность", percentage(state.reading?.moisture))
            StatusLine("Сырой сигнал ADC", state.reading?.raw?.toString() ?: "—")
            StatusLine("Температура", state.reading?.temperature?.let { "%.1f °C".format(it) } ?: "Датчик недоступен")
            Text("Влажность не калибрована. Это относительный сигнал, а не абсолютное содержание воды в почве.", color = Quiet, style = MaterialTheme.typography.bodyMedium)
        }
        if(state.busy) LinearProgressIndicator(Modifier.fillMaxWidth(), color = Mint)
        Action(if(state.busy) "Сохраняем…" else "Новое измерение", Icons.Outlined.Add, wifi && !state.busy && state.active != false, capture)
        OutlinedButton(onClick = { onNavigate(Destination.History) }, modifier = Modifier.fillMaxWidth()) { Text("История измерений") }
        TextButton(onClick = { onNavigate(Destination.Analysis) }) { Text("ИИ-анализ корней"); Spacer(Modifier.width(8.dp)); Icon(Icons.AutoMirrored.Outlined.ArrowForward,null) }
        latest?.let { TextButton(onClick = { onOpen(it.id) }) { Text("Открыть последнее измерение") } }
        state.sensorError?.let { Notice(it, true) }
    }
}

@Composable private fun DevicesScreen(state: DeviceUi, wifiMessage: String, wifi: Boolean, connect: (String) -> Unit, check: () -> Unit, permissions: () -> Unit) {
    val context = LocalContext.current
    var ip by rememberSaveable(state.sensorIp) { mutableStateOf(state.sensorIp) }
    Page("Подключение", "Камера и датчики — две независимые платы в одной сети.") {
        Notice(wifiMessage, !wifi)
        Action("Открыть настройки Wi-Fi", Icons.Outlined.Wifi) { context.startActivity(Intent(Settings.ACTION_WIFI_SETTINGS)) }
        TextButton(onClick = permissions) { Text("Разрешить определение имени Wi-Fi") }
        Text("Выберите RHIZON-CAM в настройках. Пароль: Rhizon2026. Согласитесь остаться в сети без интернета.", color = Quiet)
        InstrumentPanel {
            Text("ESP32-CAM", style = MaterialTheme.typography.titleLarge)
            Text("192.168.4.1 · /capture", color = Quiet)
            StatusLine("Состояние", when(state.cameraConnected) { true -> "JPEG получен"; false -> "Нет ответа"; null -> "Не проверена" }, state.cameraConnected)
            StatusLine("Проверка", stamp(state.cameraUpdatedAt))
            OutlinedButton(onClick = check, enabled = wifi && !state.busy, modifier = Modifier.fillMaxWidth()) { Text("Проверить камеру") }
            state.cameraError?.let { Text(it, color = Coral) }
        }
        InstrumentPanel {
            Text("ESP32 DevKit", style = MaterialTheme.typography.titleLarge)
            Text("Укажите фактический IP из Serial Monitor платы. Он выдаётся автоматически и может измениться.", color = Quiet)
            OutlinedTextField(ip, { ip = it }, label = { Text("IP датчиков") }, placeholder = { Text("Например, 192.168.4.2") }, singleLine = true, modifier = Modifier.fillMaxWidth(), isError = ip.isNotEmpty() && !validSensorIp(ip))
            Action(if(state.connecting) "Проверяем…" else "Проверить и сохранить IP", Icons.Outlined.Link, wifi && !state.connecting && validSensorIp(ip)) { connect(ip) }
            StatusLine("Статус", if(state.sensorConnected) "Подключён" else "Нет подключения", state.sensorConnected)
            StatusLine("Выключатель", when(state.active) { true -> "ON"; false -> "OFF"; null -> "Неизвестно" }, state.active)
            state.sensorError?.let { Text(it, color = Coral) }
        }
        Notice("Если ответа нет: проверьте питание обеих плат, IP DevKit и сеть телефона. Закройте /stream в браузере: однопоточный сервер камеры может быть занят трансляцией. VPN также может мешать локальному соединению.")
        Notice("События выключателя фиксируются, пока приложение открыто. После запуска текущее measurement_id становится исходным; старое событие не импортируется.")
    }
}

@Composable private fun CameraScreen(state: DeviceUi, wifi: Boolean, rows: List<Measurement>, capture: () -> Unit, preview: () -> Unit, gallery: () -> Unit) {
    Page("Камера", "Настоящий JPEG напрямую с ESP32-CAM") {
        Photo(state.preview ?: rows.firstOrNull { it.photoPath != null }?.photoPath?.let(::File))
        Text(if(state.preview != null) "Предпросмотр · ${stamp(state.cameraUpdatedAt)}" else "Последний сохранённый снимок", color = Quiet)
        if(state.busy) LinearProgressIndicator(Modifier.fillMaxWidth(), color = Mint)
        Action("Снять и сохранить измерение", Icons.Outlined.PhotoCamera, wifi && !state.busy && state.active != false, capture)
        OutlinedButton(onClick = preview, enabled = wifi && !state.busy, modifier = Modifier.fillMaxWidth()) { Text("Обновить предпросмотр") }
        TextButton(onClick = gallery) { Text("Галерея в истории · ${rows.count { it.photoPath != null }} фото") }
        state.cameraError?.let { Notice(it, true) }
        Text("При сохранении приложение запрашивает свежие показания и новый кадр. Время показаний и время фотографии записываются отдельно.", color = Quiet)
    }
}

@Composable private fun HistoryScreen(rows: List<Measurement>, open: (String) -> Unit, onExport: () -> Unit) {
    var from by rememberSaveable { mutableStateOf("") }
    var until by rememberSaveable { mutableStateOf("") }
    var photosOnly by rememberSaveable { mutableStateOf(false) }
    var compareIds by rememberSaveable { mutableStateOf(listOf<String>()) }
    var comparing by rememberSaveable { mutableStateOf(false) }
    fun date(value: String) = runCatching { LocalDate.parse(value) }.getOrNull()
    val start = date(from); val end = date(until)
    val invalid = (from.isNotBlank() && start == null) || (until.isNotBlank() && end == null) || (start != null && end != null && start > end)
    val filtered = rows.filter { row ->
        val day = Instant.ofEpochMilli(row.createdAt).atZone(ZoneId.systemDefault()).toLocalDate()
        !invalid && (start == null || day >= start) && (end == null || day <= end) && (!photosOnly || row.photoPath != null)
    }
    if(comparing) {
        Page("Сравнение", "Сопоставление сохранённых данных без ИИ-оценки") {
            OutlinedButton(onClick = { comparing = false }) { Text("Назад к истории") }
            compareIds.mapNotNull { id -> rows.find { it.id == id } }.forEach { row -> InstrumentPanel {
                Text(stamp(row.createdAt), style = MaterialTheme.typography.titleMedium); Photo(row.photoPath?.let(::File)); ReadingRows(row)
            } }
            Text("Разница относительной влажности не доказывает изменение состояния корня. Снимки могут отличаться масштабом и ракурсом.", color = Quiet)
        }; return
    }
    LazyColumn(Modifier.fillMaxSize().imePadding().padding(horizontal = 20.dp), contentPadding = PaddingValues(top=12.dp,bottom=24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
        item { Text("Измерения", style = MaterialTheme.typography.headlineLarge) }
        item { Text("${rows.size} сохранено на этом телефоне", color = Quiet) }
        item { Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            OutlinedTextField(from, { from=it }, label = { Text("С даты · ГГГГ-ММ-ДД") }, modifier = Modifier.fillMaxWidth(), singleLine = true, isError = from.isNotEmpty() && start == null)
            OutlinedTextField(until, { until=it }, label = { Text("По дату · ГГГГ-ММ-ДД") }, modifier = Modifier.fillMaxWidth(), singleLine = true, isError = until.isNotEmpty() && end == null)
            if(invalid) Text("Проверьте даты и порядок диапазона", color = Coral)
            Row(verticalAlignment = Alignment.CenterVertically) { Checkbox(photosOnly, {photosOnly=it}); Text("Только с фотографиями") }
            OutlinedButton(onClick = onExport, enabled = rows.isNotEmpty(), modifier = Modifier.fillMaxWidth()) { Icon(Icons.Outlined.FileDownload,null); Spacer(Modifier.width(8.dp)); Text("Экспорт всех: CSV + JPEG") }
            if(compareIds.isNotEmpty()) Button(onClick = { comparing=true }, enabled = compareIds.size == 2, modifier = Modifier.fillMaxWidth()) { Text("Сравнить выбранные · ${compareIds.size}/2") }
        } }
        if(filtered.isEmpty()) item { Notice(if(rows.isEmpty()) "История пуста. Подключите прибор и создайте первое измерение." else "В выбранном диапазоне нет измерений.") }
        items(filtered, key = { it.id }) { row ->
            Surface(onClick = { open(row.id) }, color = Panel, shape = RoundedCornerShape(16.dp), modifier = Modifier.fillMaxWidth()) {
                Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(Modifier.weight(1f)) { Text(row.plant.ifEmpty { "Корневая система" }, style = MaterialTheme.typography.titleMedium); Text(stamp(row.createdAt), color = Quiet, style = MaterialTheme.typography.bodyMedium) }
                        Checkbox(row.id in compareIds, { checked -> compareIds = if(checked) (compareIds+row.id).takeLast(2) else compareIds-row.id })
                    }
                    row.photoPath?.let { AsyncImage(File(it), "Фото корня", Modifier.fillMaxWidth().height(150.dp), contentScale = ContentScale.Fit) }
                    StatusLine("Влажность · относит.", percentage(row.moisture))
                    Text(when(row.photoState) { "ready" -> "Фото сохранено"; "pending" -> "Получаем фото…"; else -> "Фото недоступно · можно повторить" }, color = if(row.photoState == "ready") Mint else Coral, style = MaterialTheme.typography.bodyMedium)
                }
            }
        }
    }
}

@Composable private fun ReadingRows(row: Measurement) {
    StatusLine("Относительная влажность", percentage(row.moisture))
    StatusLine("ADC", row.raw?.toString() ?: "Нет показаний")
    StatusLine("Температура", row.temperature?.let { "%.1f °C".format(it) } ?: "Датчик недоступен")
    StatusLine("Показания получены", stamp(row.sensorAt))
    StatusLine("Фото получено", stamp(row.photoAt))
}
@Composable private fun MeasurementDetails(row: Measurement, busy: Boolean, retry: (String) -> Unit, annotate: (String,String,String) -> Unit, onDelete: () -> Unit) {
    var plant by rememberSaveable(row.id) { mutableStateOf(row.plant) }
    var note by rememberSaveable(row.id) { mutableStateOf(row.note) }
    var confirm by remember { mutableStateOf(false) }
    Page(row.plant.ifEmpty { "Корневая система" }, stamp(row.createdAt)) {
        Photo(row.photoPath?.let(::File))
        if(row.photoPath == null) {
            Notice(row.photoError ?: "Фото ещё не получено", row.photoState == "unavailable")
            Action("Повторить запрос фотографии", Icons.Outlined.Refresh, !busy) { retry(row.id) }
            Text("Повторный запрос создаёт новый кадр сейчас; он не восстанавливает прошлое состояние корня.", color = Quiet)
        }
        InstrumentPanel { ReadingRows(row); Text("Влажность относительная и не калибрована.", color = Quiet) }
        OutlinedTextField(plant, {plant=it.take(120)}, label={Text("Растение / идентификатор")}, modifier=Modifier.fillMaxWidth())
        OutlinedTextField(note, {note=it.take(4000)}, label={Text("Заметки исследователя")}, modifier=Modifier.fillMaxWidth(), minLines=3)
        Action("Сохранить заметку", Icons.Outlined.Save) { annotate(row.id,plant,note) }
        TextButton(onClick={confirm=true}) { Icon(Icons.Outlined.DeleteOutline,null); Spacer(Modifier.width(8.dp)); Text("Удалить измерение") }
    }
    if(confirm) AlertDialog(onDismissRequest={confirm=false}, title={Text("Удалить измерение?")}, text={Text("Запись и её фотография будут удалены с телефона.")}, confirmButton={TextButton(onClick=onDelete){Text("Удалить")}}, dismissButton={TextButton(onClick={confirm=false}){Text("Отмена")}})
}

@Composable private fun AnalysisScreen() {
    Page("ИИ-анализ", "Проверяемые выводы начинаются с подходящих данных.") {
        Icon(Icons.Outlined.Biotech,null,Modifier.size(48.dp),tint=Mint)
        Text("Анализ пока недоступен", style=MaterialTheme.typography.headlineSmall)
        Text("Модель сегментации корней ещё не подключена и не проверена на данных RHIZON.", color=Quiet)
        InstrumentPanel {
            Text("Что подготовлено",style=MaterialTheme.typography.titleMedium)
            Text("Фотографии и показания хранятся вместе. Их можно экспортировать для разметки и обучения модели.")
            Text("Длина и толщина требуют известного масштаба в кадре. Один некалиброванный снимок не даёт достоверных размеров.",color=Quiet)
        }
        Text("Следующие возможности",style=MaterialTheme.typography.titleMedium)
        Text("Сегментация видимых корней · ветвление · динамика роста · сравнение измерений",color=Quiet)
        Notice("3D-реконструкция потребует нескольких подходящих перекрывающихся ракурсов и калибровки. Модель скрытых корней по одному фото не строится.")
    }
}
@Composable private fun AssistantScreen() {
    Page("ИИ-ассистент", "Объяснение наблюдений и истории исследования") {
        Icon(Icons.AutoMirrored.Outlined.Chat,null,Modifier.size(44.dp),tint=Mint)
        Text("Провайдер пока не подключён",style=MaterialTheme.typography.headlineSmall)
        Text("В этой нативной версии интерфейс для подключения ИИ подготовлен. Ответов-заглушек нет.",color=Quiet)
        InstrumentPanel {
            Text("Вопросы для будущего ассистента",style=MaterialTheme.typography.titleMedium)
            Text("Как сравнивать ракурсы корня?\nКак калибровать относительный сигнал влажности?\nКакие снимки пригодны для измерения роста?")
        }
        Notice("Groq-ассистент предыдущей версии работает через Python-сервер. Для нативной интеграции потребуется доступный HTTPS backend и авторизация. API-ключи в APK не хранятся.")
    }
}
@Composable private fun SettingsScreen(count: Int, permissions: () -> Unit, onExport: () -> Unit) {
    Page("Настройки", "RHIZON WiFi · нативный Android 2.0") {
        InstrumentPanel {
            StatusLine("Хранилище", "На этом телефоне")
            StatusLine("Измерений",count.toString())
            Text("Фотографии и записи доступны без интернета. Удаление приложения удалит локальные данные; предварительно сделайте экспорт.",color=Quiet)
            Action("Экспортировать историю и фото",Icons.Outlined.FileDownload,count>0,onExport)
        }
        OutlinedButton(onClick=permissions,modifier=Modifier.fillMaxWidth()){Text("Разрешения Wi-Fi")}
        Text("Автоматические измерения",style=MaterialTheme.typography.titleMedium)
        Text("Опрос выполняется примерно раз в 1,5 секунды, пока приложение на экране. Событие — увеличение measurement_id при включённом DevKit. После возврата текущее значение принимается за исходное.",color=Quiet)
        Notice("Прошивка не передаёт уникальный ID загрузки. Приложение распознаёт уменьшение счётчика, но перезапуск с таким же или большим значением может быть неотличим от продолжения работы. История не является журналом всех событий выключателя.")
        Text("Научные ограничения",style=MaterialTheme.typography.titleMedium)
        Text("Влажность относительная. DS18B20 в предоставленной прошивке ещё нет. ИИ-модель, оценки здоровья и 3D требуют отдельной проверки.",color=Quiet)
    }
}
