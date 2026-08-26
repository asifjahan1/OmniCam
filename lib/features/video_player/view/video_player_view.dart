import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:get/get.dart';
import 'package:nexcam/app/theme/app_theme.dart';

class VideoPlayerView extends StatefulWidget {
  const VideoPlayerView({super.key});

  @override
  State<VideoPlayerView> createState() => _VideoPlayerViewState();
}

class _VideoPlayerViewState extends State<VideoPlayerView> {
  late VlcPlayerController _videoPlayerController;
  bool _isPlayerInitialized = false;
  String? _videoPath;

  @override
  void initState() {
    super.initState();
    // Path should be passed in arguments
    _videoPath = Get.arguments as String?;
    
    if (_videoPath != null && _videoPath!.isNotEmpty) {
      _videoPlayerController = VlcPlayerController.file(
        File(_videoPath!),
        hwAcc: HwAcc.full,
        autoPlay: true,
        options: VlcPlayerOptions(),
      )..initialize().then((_) {
          if (mounted) {
            setState(() {
              _isPlayerInitialized = true;
            });
          }
        });
    }
  }

  @override
  void dispose() {
    if (_videoPath != null && _videoPath!.isNotEmpty) {
      _videoPlayerController.stopRendererScanning();
      _videoPlayerController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_videoPath == null || _videoPath!.isEmpty) {
      return Scaffold(
        backgroundColor: NexColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: const Center(
          child: Text(
            'Error: Video path not provided',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          Center(
            child: _isPlayerInitialized
                ? VlcPlayer(
                    controller: _videoPlayerController,
                    aspectRatio: 16 / 9,
                    placeholder: const Center(child: CircularProgressIndicator()),
                  )
                : CircularProgressIndicator(color: NexColors.accent),
          ),
          
          // Back Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 10,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 24),
              onPressed: () => Get.back(),
            ),
          ),
        ],
      ),
    );
  }
}
