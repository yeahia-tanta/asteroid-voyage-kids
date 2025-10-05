// lib/core/navigation_observer.dart
import 'package:flutter/material.dart';

/// Global RouteObserver to listen for navigation changes across the app.
/// Add it to MaterialApp.navigatorObservers and subscribe from pages via RouteAware.
final RouteObserver<PageRoute<dynamic>> routeObserver =
    RouteObserver<PageRoute<dynamic>>();
