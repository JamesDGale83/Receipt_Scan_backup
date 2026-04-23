/*
NOTES

frontend\ios\Flutter\NOTES.md

color pallet location
    'theme/app_colors.dart';


 */

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'theme/theme_notifier.dart';
import 'theme/theme_data.dart';
import 'package:learn_the_basics/screens/home_page.dart';
import 'core/api_client.dart';


/////////////////// PAGES GO HERE ////
import 'screens/log_in.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ChangeNotifierProvider(
    create: (_) => ThemeNotifier(),
    child: MyApp(),
  ));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    // Provide the navigator key to the API client for global redirects (like 401)
    ApiClient.navigatorKey = _navigatorKey;
  }
  String buttonName = 'Next Page';
  String buttonNameA = 'click here';
  String buttonNameB = 'click there';
  String buttonNameC = 'Click for emergency';
  String buttonNameD = 'Click for counts';
  String seeItems = 'See All Items';
  String seeReceipts = 'See All REceipts';
  String settings = 'Settings';
  String resetPassword = 'Reset Password';
  int currentIndex = 0;
  int counts = 0;

  bool _isClicked = false;

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppThemes.lightTheme,
      darkTheme: AppThemes.darkTheme,
      themeMode: themeNotifier.mode,
      initialRoute: '/',
      routes: {
        // goes to log in screen //
        '/': (context) => const LogIn(),

        //goes to home_page.dart
        '/homePage': (context) => const HomePage(),

        ////// Scaffold here should get replaced with screen
        '/home': (context) => Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,

          appBar: AppBar(
            title: const Text('RecieptScan App'),
            actions: [
              Consumer<ThemeNotifier>(
                builder: (context, tn, _) => Switch.adaptive(
                  value: tn.isDark,
                  onChanged: (v) => tn.toggle(),
                ),
              ),
            ],
          ), // AppBar

          body: Center(
            child: currentIndex == 0
                ? SizedBox(
                    width: double.infinity,
                    height: double.infinity,

                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (BuildContext context) => LogIn(),
                              ),
                            );
                            setState(() {
                              buttonName = 'clicked';
                            });
                            ////how to print is below
                            //print("I printed something");
                          },

                          child: Text('Next page'),
                        ),

                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          ),
                          onPressed: () {
                            setState(() {
                              seeItems = 'clicked';
                            });
                            ////how to print is below
                            //print("I printed something");
                          },
                          child: Text(seeItems),
                        ),

                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          ),
                          onPressed: () {
                            setState(() {
                              seeReceipts = 'clicked';
                            });
                            ////how to print is below
                            //print("I printed something");
                          },
                          child: Text(seeReceipts),
                        ),

                        ElevatedButton(
                          ///settings button
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).colorScheme.primary,
                            foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          ),
                          onPressed: () {
                            setState(() {
                              settings = 'clicked settings';
                            });
                            ////how to print is below
                            //print("I printed something");
                          },
                          child: Text(settings),
                        ),

                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (BuildContext context) {
                                  return SecondPage();
                                },
                              ),
                            );
                          },
                          child: const Text('Press'),
                        ),
                      ],
                    ),
                  )
                : currentIndex == 1
                ? GestureDetector(
                    onTap: () {
                      setState(() {
                        _isClicked = !_isClicked;
                      });
                    },
                    child: _isClicked
                        ? Image.asset('images/figma_design.png')
                        : SvgPicture.asset('images/logo.svg'),
                  )
                : SecondPage(),
          ),

          bottomNavigationBar: BottomNavigationBar(
            selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold),
            unselectedLabelStyle: const TextStyle(
              fontWeight: FontWeight.normal,
            ),

            items: [
              BottomNavigationBarItem(
                label: 'home',
                icon: Icon(Icons.home),
              ),

              BottomNavigationBarItem(
                label: 'menu',
                icon: Icon(Icons.menu), // put hamburger menu here
              ),

              BottomNavigationBarItem(
                label: 'tornado',
                icon: Icon(Icons.tornado),
              ),

              BottomNavigationBarItem(
                label: 'settings',
                icon: Icon(Icons.settings, color: Colors.blueGrey),
              ),
            ],

            currentIndex: currentIndex,
            onTap: (int index) {
              setState(() {
                currentIndex = index;
              });
            },
          ),
        ),
      },
    );
  }
}

class FirstPage extends StatelessWidget {
  const FirstPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Title')),

      body: Center(
        child: ElevatedButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (BuildContext context) {
                  return SecondPage();
                },
              ),
            );
          },
          child: const Text('Press'),
        ),
      ),
    );
  }

  ///widget Build
}

/// frist page end

class SecondPage extends StatefulWidget {
  const SecondPage({super.key});

  @override
  State<SecondPage> createState() => _SecondPageState();
}

class _SecondPageState extends State<SecondPage> {
  String pageTwo = 'page TWO';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Second Page')),
      body: Center(
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Theme.of(context).colorScheme.onPrimary,
          ),
          onPressed: () {
            setState(() {
              pageTwo = 'clicked';
            });
          },
          child: const Text('next Page'),
        ),
      ),
    );
  }
}

class MyAppExt extends StatefulWidget {
  const MyAppExt({super.key});

  @override
  State<MyAppExt> createState() => _MyAppExtState();
}

class _MyAppExtState extends State<MyAppExt> {
  @override
  Widget build(BuildContext context) {
    return Scaffold();
  }
}
