import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const WeatherAssistantApp());

class WeatherAssistantApp extends StatelessWidget {
  const WeatherAssistantApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI Weather Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2563EB)),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F7FC),
      ),
      home: const WeatherHomePage(),
    );
  }
}

class WeatherData {
  final String city;
  final double temperature;
  final double feelsLike;
  final int humidity;
  final double wind;
  final int code;
  final List<double> hourlyTemps;
  final List<String> hourlyTimes;
  final List<double> dailyMax;
  final List<double> dailyMin;
  final List<String> dailyDates;
  final List<int> dailyCodes;

  WeatherData({
    required this.city, required this.temperature, required this.feelsLike,
    required this.humidity, required this.wind, required this.code,
    required this.hourlyTemps, required this.hourlyTimes,
    required this.dailyMax, required this.dailyMin,
    required this.dailyDates, required this.dailyCodes,
  });

  String get condition => weatherLabel(code);
  String get emoji => weatherEmoji(code);
}

String weatherLabel(int code) {
  if (code == 0) return 'Clear sky';
  if ([1, 2].contains(code)) return 'Mainly clear / partly cloudy';
  if (code == 3) return 'Overcast';
  if ([45, 48].contains(code)) return 'Fog';
  if ([51, 53, 55, 56, 57].contains(code)) return 'Drizzle';
  if ([61, 63, 65, 66, 67, 80, 81, 82].contains(code)) return 'Rain';
  if ([71, 73, 75, 77, 85, 86].contains(code)) return 'Snow';
  if ([95, 96, 99].contains(code)) return 'Thunderstorm';
  return 'Changing conditions';
}

String weatherEmoji(int code) {
  if (code == 0) return '☀️';
  if ([1, 2].contains(code)) return '🌤️';
  if (code == 3) return '☁️';
  if ([45, 48].contains(code)) return '🌫️';
  if ([51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82].contains(code)) return '🌧️';
  if ([71, 73, 75, 77, 85, 86].contains(code)) return '❄️';
  if ([95, 96, 99].contains(code)) return '⛈️';
  return '🌡️';
}

class WeatherService {
  Future<WeatherData> fetch(String city) async {
    final geoUri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': city, 'count': '1', 'language': 'en', 'format': 'json'
    });
    final geoResponse = await http.get(geoUri).timeout(const Duration(seconds: 15));
    if (geoResponse.statusCode != 200) throw Exception('Could not search for this city.');
    final geoJson = jsonDecode(geoResponse.body) as Map<String, dynamic>;
    final results = (geoJson['results'] as List?) ?? [];
    if (results.isEmpty) throw Exception('City not found. Try another city name.');
    final place = results.first as Map<String, dynamic>;
    final lat = (place['latitude'] as num).toDouble();
    final lon = (place['longitude'] as num).toDouble();
    final displayCity = '${place['name']}, ${place['country'] ?? ''}'.trim();

    final weatherUri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': '$lat',
      'longitude': '$lon',
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,wind_speed_10m',
      'hourly': 'temperature_2m,precipitation_probability',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset',
      'forecast_days': '7',
      'timezone': 'auto',
    });
    final response = await http.get(weatherUri).timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) throw Exception('Weather service is unavailable.');
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final current = data['current'] as Map<String, dynamic>;
    final hourly = data['hourly'] as Map<String, dynamic>;
    final daily = data['daily'] as Map<String, dynamic>;
    final times = (hourly['time'] as List).cast<String>();
    final temps = (hourly['temperature_2m'] as List).map((e) => (e as num).toDouble()).toList();
    final now = DateTime.now();
    int start = times.indexWhere((t) => !DateTime.parse(t).isBefore(now));
    if (start < 0) start = 0;
    final end = (start + 8 < temps.length) ? start + 8 : temps.length;
    return WeatherData(
      city: displayCity,
      temperature: (current['temperature_2m'] as num).toDouble(),
      feelsLike: (current['apparent_temperature'] as num).toDouble(),
      humidity: (current['relative_humidity_2m'] as num).toInt(),
      wind: (current['wind_speed_10m'] as num).toDouble(),
      code: (current['weather_code'] as num).toInt(),
      hourlyTemps: temps.sublist(start, end),
      hourlyTimes: times.sublist(start, end),
      dailyMax: (daily['temperature_2m_max'] as List).map((e) => (e as num).toDouble()).toList(),
      dailyMin: (daily['temperature_2m_min'] as List).map((e) => (e as num).toDouble()).toList(),
      dailyDates: (daily['time'] as List).cast<String>(),
      dailyCodes: (daily['weather_code'] as List).map((e) => (e as num).toInt()).toList(),
    );
  }
}

class ChatMessage {
  final String text;
  final bool fromUser;
  ChatMessage(this.text, this.fromUser);
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});
  @override
  State<WeatherHomePage> createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final service = WeatherService();
  final cityController = TextEditingController(text: 'Chennai');
  final questionController = TextEditingController();
  WeatherData? weather;
  bool loading = false;
  String? error;
  final List<ChatMessage> messages = [
    ChatMessage('Hi! I can answer questions about the current weather and forecast. Try asking: “Should I carry an umbrella?”', false)
  ];

  @override
  void initState() { super.initState(); loadWeather('Chennai'); }

  @override
  void dispose() {
    cityController.dispose();
    questionController.dispose();
    super.dispose();
  }

  Future<void> loadWeather(String city) async {
    setState(() { loading = true; error = null; });
    try {
      final result = await service.fetch(city.trim());
      if (!mounted) return;
      setState(() { weather = result; cityController.text = city.trim(); });
    } catch (e) {
      if (!mounted) return;
      setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String answerQuestion(String q) {
    final w = weather;
    if (w == null) return 'Please load a city weather report first.';
    final lower = q.toLowerCase();
    final tamil = RegExp(r'[\u0B80-\u0BFF]').hasMatch(q);
    final rain = w.dailyCodes.any((c) => [51,53,55,61,63,65,80,81,82,95,96,99].contains(c));
    if (lower.contains('rain') || lower.contains('umbrella') || lower.contains('மழை') || lower.contains('குடை')) {
      if (tamil) return rain ? 'இந்த 7 நாள் forecast-ல் மழைக்கான அறிகுறி உள்ளது. வெளியே செல்லும்போது குடை எடுத்துச் செல்லுங்கள்.' : 'தற்போதைய 7 நாள் forecast-ல் மழை நிலைகள் உள்ளன. குடை எடுத்துச் செல்வது நல்லது.';
      return rain ? 'Rain appears in the 7-day forecast. Carry an umbrella when going out, and check the hourly forecast before travelling.' : 'The 7-day forecast does not currently show a rain-coded day. Check the hourly forecast before you leave.';
    }
    if (lower.contains('wear') || lower.contains('dress') || lower.contains('clothes') || lower.contains('உடை')) {
      if (tamil) return 'இப்போது ${w.temperature.round()}°C. லேசான, காற்றோட்டமான உடை அணிவது வசதியாக இருக்கும். வெளியே செல்லும் முன் forecast-ஐ மீண்டும் பாருங்கள்.';
      return 'It is ${w.temperature.round()}°C now. Light, breathable clothing should be comfortable. Recheck the forecast before heading out.';
    }
    if (lower.contains('hot') || lower.contains('temperature') || lower.contains('வெப்ப')) {
      if (tamil) return 'இப்போது ${w.temperature.round()}°C; உணரப்படும் வெப்பநிலை ${w.feelsLike.round()}°C. தண்ணீர் குடித்து, அதிக வெயிலில் நீண்ட நேரம் இருக்க வேண்டாம்.';
      return 'Current temperature is ${w.temperature.round()}°C and it feels like ${w.feelsLike.round()}°C. Stay hydrated and avoid prolonged exposure to strong sun.';
    }
    if (lower.contains('humidity') || lower.contains('ஈரப்பதம்')) {
      return 'Relative humidity is ${w.humidity}%. ${w.humidity >= 70 ? 'It may feel humid and sticky.' : 'Humidity is not especially high right now.'}';
    }
    if (lower.contains('wind') || lower.contains('காற்று')) {
      return 'Current wind speed is ${w.wind.toStringAsFixed(1)} km/h.';
    }
    return 'For ${w.city}, it is ${w.temperature.round()}°C with ${w.condition.toLowerCase()}. Feels like ${w.feelsLike.round()}°C, humidity ${w.humidity}%, and wind ${w.wind.toStringAsFixed(1)} km/h. Ask me about rain, temperature, humidity, wind, or what to wear.';
  }

  void sendQuestion() {
    final q = questionController.text.trim();
    if (q.isEmpty) return;
    setState(() {
      messages.add(ChatMessage(q, true));
      messages.add(ChatMessage(answerQuestion(q), false));
      questionController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final w = weather;
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.wb_cloudy_rounded, color: Color(0xFF2563EB)),
          SizedBox(width: 9),
          Text('AI Weather Assistant', style: TextStyle(fontWeight: FontWeight.bold))
        ]),
        backgroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () => loadWeather(cityController.text),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(children: [
              Expanded(child: TextField(
                controller: cityController,
                textInputAction: TextInputAction.search,
                onSubmitted: loadWeather,
                decoration: InputDecoration(
                  hintText: 'Search city',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                  filled: true, fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                ),
              )),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: loading ? null : () => loadWeather(cityController.text),
                icon: const Icon(Icons.search), style: IconButton.styleFrom(minimumSize: const Size(52, 52)),
              )
            ]),
            const SizedBox(height: 16),
            if (loading) const LinearProgressIndicator(),
            if (error != null) Card(color: Colors.red.shade50, child: Padding(
              padding: const EdgeInsets.all(14), child: Text(error!, style: TextStyle(color: Colors.red.shade900))
            )),
            if (w != null) ...[
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF2563EB), Color(0xFF60A5FA)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(w.city, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 10),
                  Row(children: [
                    Text(w.emoji, style: const TextStyle(fontSize: 54)),
                    const SizedBox(width: 12),
                    Text('${w.temperature.round()}°', style: const TextStyle(color: Colors.white, fontSize:  60, fontWeight: FontWeight.w300)),
                  ]),
                  Text(w.condition, style: const TextStyle(color: Colors.white, fontSize: 17)),
                  Text('Feels like ${w.feelsLike.round()}°C', style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 18),
                  Row(children: [
                    _metric(Icons.water_drop_outlined, 'Humidity', '${w.humidity}%'),
                    _metric(Icons.air, 'Wind', '${w.wind.toStringAsFixed(1)} km/h'),
                  ])
                ]),
              ),
              const SizedBox(height: 20),
              _sectionTitle('Next hours'),
              SizedBox(height: 112, child: ListView.separated(
                scrollDirection: Axis.horizontal, itemCount: w.hourlyTemps.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) => Container(
                  width: 76, padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    Text(w.hourlyTimes[i].substring(11, 16), style: const TextStyle(fontSize: 12)),
                    const Icon(Icons.thermostat, color: Color(0xFF2563EB)),
                    Text('${w.hourlyTemps[i].round()}°', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ]),
                ),
              )),
              const SizedBox(height: 20),
              _sectionTitle('7-day forecast'),
              ...List.generate(w.dailyDates.length, (i) => Card(
                color: Colors.white, elevation: 0,
                child: ListTile(
                  leading: Text(weatherEmoji(w.dailyCodes[i]), style: const TextStyle(fontSize: 25)),
                  title: Text(_weekday(w.dailyDates[i])),
                  subtitle: Text(weatherLabel(w.dailyCodes[i])),
                  trailing: Text('${w.dailyMax[i].round()}° / ${w.dailyMin[i].round()}°', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              )),
            ],
            const SizedBox(height: 20),
            _sectionTitle('Ask your weather assistant'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                SizedBox(
                  height: 210,
                  child: ListView.builder(
                    itemCount: messages.length,
                    itemBuilder: (context, i) {
                      final m = messages[i];
                      return Align(
                        alignment: m.fromUser ? Alignment.centerRight : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 290),
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: m.fromUser ? const Color(0xFFDBEAFE) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(m.text),
                        ),
                      );
                    },
                  ),
                ),
                const Divider(),
                Row(children: [
                  Expanded(child: TextField(
                    controller: questionController,
                    onSubmitted: (_) => sendQuestion(),
                    decoration: const InputDecoration(
                      hintText: 'Ask about rain, temperature...',
                      border: InputBorder.none,
                    ),
                  )),
                  IconButton.filled(onPressed: sendQuestion, icon: const Icon(Icons.send))
                ])
              ]),
            ),
            const SizedBox(height: 12),
            const Text('Weather data: Open-Meteo. Forecasts are estimates and may change.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black54, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _metric(IconData icon, String label, String value) => Expanded(child: Row(children: [
    Icon(icon, color: Colors.white, size: 20), const SizedBox(width: 6),
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
      Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
    ])
  ]));

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
  );

  String _weekday(String date) {
    final d = DateTime.parse(date);
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${names[d.weekday - 1]}  ${d.day}/${d.month}';
  }
}
