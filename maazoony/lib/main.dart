import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'dart:async';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {

  const MyApp({super.key,});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: WebViewScreen(),
    );
  }
}

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key});

  @override
  _WebViewScreenState createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late WebViewController _controller;
  bool isConnected = false;
  bool isPageLoaded = false;
  late StreamSubscription<ConnectivityResult> _subscription;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse("https://www.mazoony.net/"))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (url) async {
            await _controller.runJavaScript('''
            var meta = document.createElement('meta');
            meta.name = 'viewport';
            meta.content = 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no';
              document.getElementsByTagName('head')[0].appendChild(meta);
            ''');
            setState(() {
              isPageLoaded = true;
              ListenOnValue.expensesNotifier.value = isConnected;
            });
          },
          
        ),
      );
    _checkConnectivity();
    _subscription = Connectivity().onConnectivityChanged.listen((result) {
      setState(() {
        isConnected = (result != ConnectivityResult.none);
      });
      if (isConnected && !isPageLoaded) {
        _controller.reload(); // Reload only if the page wasn't loaded before
      }
      ListenOnValue.expensesNotifier.value = isConnected;
    });
  }

  Future<void> _checkConnectivity() async {
    var result = await Connectivity().checkConnectivity();
    setState(() {
      isConnected = (result != ConnectivityResult.none);
      ListenOnValue.expensesNotifier.value = isConnected;
    });
  }

  Future<bool> _onWillPop() async {
    if(await _controller.canGoBack()){
      _controller.goBack();
      return false;
    }
    return true;
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (b, x) async => _onWillPop,
      child: ValueListenableBuilder(
        valueListenable: ListenOnValue.expensesNotifier,
        builder: (context, value, child){
          return SafeArea(
            child: Scaffold(
              body: Stack(
                children: [
                  // WebView (Stays even when disconnected)
                  child!,
                  // No Internet Screen (Overlaps WebView when disconnected)
                  if (!value)
                    Container(
                      color: Colors.white,
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.wifi_off, size: 80, color: Colors.grey),
                            SizedBox(height: 20),
                            Text(
                              "No Internet Connection",
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
        child: WebViewWidget(controller: _controller),
      ),
    );

  }
}

class ListenOnValue {
  static ValueNotifier<bool> expensesNotifier = ValueNotifier(false);
}