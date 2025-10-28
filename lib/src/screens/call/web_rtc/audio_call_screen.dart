// ignore_for_file: must_be_immutable, depend_on_referenced_packages, constant_identifier_names, avoid_print, non_constant_identifier_names, unused_field, deprecated_member_use

//
import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart' as getx;
import 'package:hive/hive.dart';
import 'package:lottie/lottie.dart';
import 'package:whoxachat/app.dart';
import 'package:whoxachat/controller/call_controller.dart/get_roomId_controller.dart';
import 'package:whoxachat/controller/user_chatlist_controller.dart';
import 'package:whoxachat/main.dart';
import 'package:whoxachat/native_controller/audio_native_controller.dart';
import 'package:whoxachat/src/Notification/one_signal_service.dart';
import 'package:whoxachat/src/global/api_helper.dart';
import 'package:whoxachat/src/global/common_widget.dart';
import 'package:whoxachat/src/global/global.dart';
import 'package:whoxachat/src/global/strings.dart';
import 'package:whoxachat/src/screens/call/web_rtc/joiend_users.dart';
import 'package:whoxachat/src/screens/layout/bottombar.dart';
import 'package:peerdart/peerdart.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:convert/convert.dart';

class AudioCallScreen extends StatefulWidget {
  String? roomID;
  String? isGroupCall;
  String conversation_id;
  String receiverImage;
  String receiverUserName;
  bool isCaller = false;
  AudioCallScreen(
      {super.key,
      this.roomID,
      this.isGroupCall,
      required this.conversation_id,
      required this.receiverImage,
      required this.receiverUserName,
      this.isCaller = false});

  @override
  State<AudioCallScreen> createState() => _AudioCallScreenState();
}

class _AudioCallScreenState extends State<AudioCallScreen> {
  Peer? myPeer;
  Map<String, MediaConnection> peers = {};

  RTCVideoRenderer localRenderer = RTCVideoRenderer();

  final Map<String, RTCVideoRenderer> remoteRenderers = {};

  final RoomIdController roomIdController = getx.Get.put(RoomIdController());

  String? peerid;
  bool inCall = false;
  bool isScreenBig = true;
  bool isReciverConnect = false;
  bool isCallCutByMe = false;
  bool isCallCutCall = false;
  // ----- Timers -----
  Timer? _checkJoinedTimer;
  Timer? _durationTimer;
  Future<void>? _delayedEndFuture;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _checkJoinedTimer = Timer.periodic(
      const Duration(seconds: 4),
      (timer) {
        if (!mounted) return; // don’t run after widget’s gone
        _checkIsRemoteUsersJoined();
      },
    );
    callingRingtone();
    _initializeRenderers();
    _delayedEndFuture = Future.delayed(const Duration(seconds: 45), () {
      if (!mounted) return;
      if (remoteRenderers.isEmpty && widget.isCaller && !isReciverConnect) {
        stopRingtone();
        roomIdController.callCutByMe(
          conversationID: widget.conversation_id,
          callType: 'audio_call',
        );
        _endCall();
      }
    });
    checkIsRemoteUsersJoined();
    roomIdController.joinUsers(
      isCaller: widget.isCaller,
      isGroupCall: bool.parse(widget.isGroupCall!),
      callback: () {
        log("callback call");
        // Do not auto-end when only one user is present (callee just joined).
        // Waiting for remote to join is handled by the existing 45s timers.
      },
    );
  }

  late Future _delayedCheckFuture;

  checkIsRemoteUsersJoined() async {
    _delayedCheckFuture = Future.delayed(
      const Duration(seconds: 45),
      () {
        if (remoteRenderers.isEmpty) {
          if (widget.isCaller == true) {
            stopRingtone();
          }
          if (isReciverConnect == false &&
              widget.isCaller == true &&
              isCallCutCall == false) {
            print("callCutByMe calling...");
            roomIdController.callCutByMe(
                conversationID: widget.conversation_id, callType: "audio_call");
          }

          setState(() {
            inCall = false;
          });
          disposeLocalRender();
          disposeRemoteRender();
          getx.Get.find<ChatListController>().forChatList();
          getx.Get.offAll(
            TabbarScreen(
              currentTab: 0,
            ),
          );
        }
      },
    );
  }

  Future<void> _initializeRenderers() async {
    await localRenderer.initialize();
    print("ROOMID ${widget.roomID}");
    await _initPeer();
  }

  void _checkIsRemoteUsersJoined() {
    if (remoteRenderers.isNotEmpty && !inCall) {
      setState(() => inCall = true);
      // start duration counter
      _startDurationTimer();
      stopRingtone();
    }
  }

  void _startDurationTimer() {
    _durationTimer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _seconds++);
    });
  }

  String getFormattedTime(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  callingRingtone() async {
    if (widget.isCaller == true && remoteRenderers.isEmpty) {
      await Helper.setSpeakerphoneOn(false);
      AudioManager.setEarpiece();

      if (Platform.isAndroid) {
        FlutterRingtonePlayer().play(
          fromAsset: 'assets/audio/calling.mp3',
          looping: true,
        );
      } else {
        AudioManager.playAudio(
          audioFile: 'calling.mp3',
        );
      }
    }
  }

  static const CLOUD_HOST = ApiHelper.baseUrlIp;
  static const CLOUD_PORT = 4001;
  static const CLOUD_SECRET_HEX =
      "13870b6c5ed22e63851fd8b0cbb77e97dadee4ef4b23da331e2705162ec21b2b";

  // static const defaultConfig = {
  //   'iceServers': [
  //     {'urls': 'stun:stun.l.google.com:19302'},
  //     {
  //       'urls': "turn:$CLOUD_HOST:4001",
  //       'username': "peerjs",
  //       'credential': "peerjsp"
  //     }
  //   ],
// };
  Map<String, dynamic> _buildIceConfig() {
    final ttl = 24 * 3600; // 24 hours
    final ts = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000 + ttl;
    final user = Hive.box(userdata).get(userId).toString();
    final username = '$ts:$user';
    final key = hex.decode(CLOUD_SECRET_HEX);
    final hmac = Hmac(sha1, key);
    final sig = hmac.convert(utf8.encode(username)).bytes;

    return {
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
        {
          'urls': [
            'turn:$CLOUD_HOST:3478?transport=udp',
            'turn:$CLOUD_HOST:3478?transport=tcp',
          ],
          'username': username,
          'credential': base64.encode(sig),
        },
      ],
    };
  }

  // static const defaultConfig = {
  //   'iceServers': [
  //     {'urls': 'stun:stun.l.google.com:19302'},
  //     {
  //       'urls': [
  //         'turn:$CLOUD_HOST:3478?transport=udp',
  //         'turn:$CLOUD_HOST:3478?transport=tcp'
  //       ],
  //       'credential':
  //           '$CLOUD_PASS', // or if you used static-auth-secret, credential = that secret
  //     },
  //   ],
  // };

  Future<void> _initPeer() async {
    try {
      myPeer = Peer(
        id: "${const Uuid().v4()}/${Hive.box(userdata).get(userId).toString()}",
        options: PeerOptions(
          port: CLOUD_PORT,
          host: CLOUD_HOST,
          secure: false,
          path: '/',
          config: _buildIceConfig(),
        ),
      );
    } catch (e) {
      print('Unhandled exception in _initPeer: $e');
    }

    myPeer!.on('open').listen((peerId) {
      final appUserId = Hive.box(userdata).get(userId);
      // final userName  = Hive.box(userdata).get(userName);
      socketIntilized.socket!.emit('join-call', {
        'room_id': widget.roomID,
        'peer_id': peerId, // IMPORTANT: send it as peer_id
        'user_id': appUserId, // your app’s user identifier
        'user_name': widget.receiverUserName,
        'call_type': 'audio_call',
      });
    });

    connectNewUser(userId, MediaStream mediaStream) async {
      print('new connected userid $userId');
      print('new connected stream $mediaStream');

      if (widget.isCaller == true && _seconds == 0) {
        startTimer();
      }
      final call = myPeer!.call(userId, mediaStream);
      print('new connected user... ${call.connectionId}');

      call.on<MediaStream>("stream").listen((stream) async {
        print("call.peer ${call.peer}");
        if (!remoteRenderers.containsKey(call.peer)) {
          RTCVideoRenderer renderer = RTCVideoRenderer();
          await renderer.initialize();
          setState(() {
            remoteRenderers[call.peer] = renderer;
          });
        }
        remoteRenderers[userId]!.srcObject = stream;
        print("remoteStream $stream");
        print("remoteRenderers length ${remoteRenderers.length}");
      });

      call.on("close").listen((onData) {
        print("call closed");
        if (remoteRenderers[userId] != null) {
          remoteRenderers[userId]!.dispose();
          remoteRenderers.remove(userId);
          print("remoteRenderers length ${remoteRenderers.length}");
        }
      });

      peers[userId] = call;
      print("peers $peers");
    }

    navigator.mediaDevices.getUserMedia({"video": false, "audio": true}).then(
        (mediaStream) async {
      localRenderer.srcObject = mediaStream;
      print('my stream $mediaStream');
      await Helper.setSpeakerphoneOn(false);

      myPeer!.on<MediaConnection>("call").listen((call) async {
        // 1) Log who’s calling
        print("📞 Incoming call from ${call.peer} to $peerid");

        // 2) Answer the call with your local media stream
        call.answer(mediaStream);

        // 3) Stop your ringing sound
        stopRingtone();

        // 4) Force audio onto the speakerphone so you can hear it
        //    (Helper.setSpeakerphoneOn comes from flutter_webrtc_helper or your own wrapper)
        try {
          await Helper.setSpeakerphoneOn(true);
        } catch (e) {
          print("⚠️ Failed to enable speakerphone: $e");
        }

        // 5) Listen for the remote stream
        call.on<MediaStream>("stream").listen((remoteStream) {
          // 5a) Debug‐print how many audio/video tracks you actually received
          final audioCount = remoteStream.getAudioTracks().length;
          final videoCount = remoteStream.getVideoTracks().length;
          print("🔊 Remote tracks – audio: $audioCount, video: $videoCount");

          // 5b) Create a renderer if needed
          if (!remoteRenderers.containsKey(call.peer)) {
            RTCVideoRenderer renderer = RTCVideoRenderer();
            renderer.initialize().then((_) {
              setState(() {
                remoteRenderers[call.peer] = renderer;
                renderer.srcObject = remoteStream;
              });
            });
          } else {
            // 5c) Attach the stream
            setState(() {
              remoteRenderers[call.peer]!.srcObject = remoteStream;
            });
          }
        });

        // 6) Keep track of this peer connection
        peers[call.peer] = call;
      });

      if (widget.isCaller == false) {
        startTimer();
      }
      socketIntilized.socket!.on('user-connected-to-call', (data) {
        final peerId = (data as Map<String, dynamic>)['peer_id'] as String;
        if (widget.isCaller) stopRingtone();
        connectNewUser(peerId, mediaStream);
        isReciverConnect = true;
      });
    });

    socketIntilized.socket!.on(
        "user-disconnected-from-call",
        (userId) => {
              print("disconnected  $userId"),
              print("peers $peers"),
              if (peers[userId] != null)
                {
                  print("disconnected userid $userId"),
                  peers[userId]!.close(),
                  if (remoteRenderers[userId] != null)
                    {
                      remoteRenderers[userId]!.dispose(),
                      remoteRenderers.remove(userId),
                      if (remoteRenderers.isEmpty)
                        {
                          socketIntilized.socket!.emit("leave-call", {
                            "room_id": widget.roomID,
                            "peer_id": myPeer!.id,
                            "call_type": "audio_call"
                          }),
                          disposeLocalRender(),
                          disposeRemoteRender(),
                          getx.Get.find<ChatListController>().forChatList(),
                          getx.Get.offAll(
                            TabbarScreen(
                              currentTab: 0,
                            ),
                          ),
                        }
                    },
                  setState(() {}),
                  print("disconnected peers[userId] ${peers[userId]}"),
                  print("remoteRenderers length ${remoteRenderers.length}"),
                }
              else
                {
                  print("peers else $peers"),
                }
            });

    socketIntilized.socket!.on("call_decline", (data) {
      print("call_decline data : $data");

      stopRingtone();
      getx.Get.find<ChatListController>().forChatList();
      getx.Get.offAll(
        TabbarScreen(
          currentTab: 0,
        ),
      );
      disposeLocalRender();
      disposeRemoteRender();
      setState(() {
        myPeer!.dispose();
      });
    });
  }

  void _endCall() {
    if (widget.isCaller == true) {
      isCallCutCall = true;
      setState(() {});
      stopRingtone();
    }
    if (isReciverConnect == false && widget.isCaller == true) {
      print("callCutByMe calling...");
      roomIdController.callCutByMe(
          conversationID: widget.conversation_id, callType: "audio_call");
    }
    peers = {};
    socketIntilized.socket!.emit("leave-call", {
      "room_id": widget.roomID,
      "peer_id": myPeer!.id, // <— send this
      "call_type": "audio_call" // <— (optional) send this too
    });

    setState(() {
      inCall = false;
    });

    disposeLocalRender();
    disposeRemoteRender();

    getx.Get.find<ChatListController>().forChatList();
    getx.Get.offAll(
      TabbarScreen(
        currentTab: 0,
      ),
    );
  }

  bool microphone = false;
  void _toggleMicrophone() {
    microphone = !microphone;
    localRenderer.srcObject!.getAudioTracks()[0].enabled == true
        ? localRenderer.srcObject!.getAudioTracks()[0].enabled = false
        : localRenderer.srcObject!.getAudioTracks()[0].enabled = true;
    setState(() {});
  }

  bool specker = false;
  void _toggleSpecker() async {
    specker == true
        ? await Helper.setSpeakerphoneOn(false)
        : await Helper.setSpeakerphoneOn(true);
    specker = !specker;
    setState(() {});
  }

  void _toggleScreenSize() {
    setState(() {
      isScreenBig = !isScreenBig;
    });
  }

  Timer? _timer;

  void startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      setState(() {
        _seconds++;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggleScreenSize,
      child: Scaffold(
        backgroundColor: appColorBlack,
        body: Stack(
          children: [
            Offstage(
              offstage: true,
              child: SizedBox(
                width: 1,
                height: 1,
                child: RTCVideoView(
                  remoteRenderers.values.isNotEmpty
                      ? remoteRenderers.values.first
                      : RTCVideoRenderer(),
                  objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                ),
              ),
            ),
            forTwo(),
            Positioned(
                top: 145,
                left: 20,
                right: 20,
                child: Column(
                  children: [
                    Text(
                      widget.receiverUserName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 20,
                        fontFamily: "Poppins",
                      ),
                    ),
                    const SizedBox(
                      height: 9,
                    ),
                    Text(
                      languageController.textTranslate('Audio Calling'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: 12,
                        fontFamily: "Poppins",
                      ),
                    ),
                    const SizedBox(
                      height: 9,
                    ),
                    Text(
                      remoteRenderers.isEmpty
                          ? "00:00"
                          : getFormattedTime(_seconds),
                      style: const TextStyle(
                        fontWeight: FontWeight.w400,
                        fontSize: 12,
                        fontFamily: "Poppins",
                      ),
                    ),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Lottie.asset(
                          'assets/Lottie ANIMATION/caller_bg_animation.json',
                          height: 200,
                          width: 200,
                          fit: BoxFit.cover,
                        ),
                        Container(
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: appColorWhite,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(100),
                            child: CustomCachedNetworkImage(
                              imageUrl: widget.receiverImage,
                              size: 129,
                              errorWidgeticon: const Icon(
                                Icons.person,
                                size: 30,
                              ),
                            ),
                          ).paddingAll(4),
                        ),
                      ],
                    ),
                  ],
                )),
            Positioned(
              top: 40,
              left: 20,
              right: 20,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Icon(
                    Icons.arrow_back,
                  ),
                  Text(
                    languageController.textTranslate('End-to-end encrypted'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w400,
                      fontSize: 12,
                      fontFamily: "Poppins",
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      joinUsers();
                    },
                    child: ClipRRect(
                      borderRadius:
                          const BorderRadius.all(Radius.circular(100)),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: appColorBlack.withOpacity(0.07),
                            ),
                            color: appColorBlack.withOpacity(0.10),
                          ),
                          child: Image.asset(
                            "assets/icons/profile-add.png",
                            height: 16,
                            width: 16,
                          ).paddingAll(9),
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
            Positioned(
              bottom: 20,
              left: 40,
              right: 40,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(38),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10.0, sigmaY: 10.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: appColorWhite.withOpacity(0.36),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        callOptionsContainer(
                          image: microphone == false
                              ? "assets/icons/mice_off.png"
                              : "assets/icons/mice_on.png",
                          onTap: _toggleMicrophone,
                        ),
                        callOptionsContainer(
                          image: specker == false
                              ? "assets/icons/volume_off.png"
                              : "assets/icons/volume_on.png",
                          onTap: _toggleSpecker,
                        ),
                        GestureDetector(
                          onTap: _endCall,
                          child: Image.asset(
                            "assets/icons/call_end.png",
                            height: 60,
                            width: 60,
                          ),
                        ),
                      ],
                    ).paddingSymmetric(
                      horizontal: 22,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  joinUsers() {
    return showDialog(
        context: context,
        barrierColor: const Color.fromRGBO(30, 30, 30, 0.37),
        builder: (BuildContext context) {
          return const JoinedUsers();
        });
  }

  Widget forTwo() {
    return Stack(
      fit: StackFit.expand,
      children: [
        CachedNetworkImage(
          imageUrl: widget.receiverImage,
          fit: BoxFit.cover,
          placeholder: (context, url) {
            return const Center(
              child: CircularProgressIndicator(
                color: appIconColor,
              ),
            );
          },
          errorWidget: (context, url, error) {
            return const Icon(
              Icons.person,
              size: 30,
            );
          },
        ),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            color: Colors.white.withOpacity(0.053),
          ),
        ),
      ],
    );
  }

  endedCall(BuildContext context) {
    return showDialog(
      barrierColor: const Color.fromRGBO(30, 30, 30, 0.37),
      context: context,
      builder: (BuildContext context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
          child: AlertDialog(
            insetPadding: const EdgeInsets.all(8),
            alignment: Alignment.bottomCenter,
            backgroundColor: Colors.white,
            elevation: 0,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(20),
              ),
            ),
            content: SizedBox(
              width: getx.Get.width,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Text(
                    languageController
                        .textTranslate('This call has already ended.'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                  Text(
                    languageController.textTranslate('Please call again.'),
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 16),
                  ),
                  const SizedBox(height: 30),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            getx.Get.offAll(
                              TabbarScreen(
                                currentTab: 0,
                              ),
                            );
                          },
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                                border:
                                    Border.all(color: chatownColor, width: 1),
                                borderRadius: BorderRadius.circular(12)),
                            child: Center(
                                child: Text(
                              languageController.textTranslate('Cancel'),
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: chatColor),
                            )),
                          ),
                        ),
                      ),
                      const SizedBox(
                        width: 10,
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            getx.Get.offAll(
                              TabbarScreen(
                                currentTab: 0,
                              ),
                            );
                          },
                          child: Container(
                            height: 40,
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: LinearGradient(
                                    colors: [secondaryColor, chatownColor],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter)),
                            child: Center(
                                child: Text(
                              languageController.textTranslate('Call Again'),
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w400,
                                  color: chatColor),
                            )),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> disposeLocalRender() async {
    if (localRenderer.srcObject != null) {
      final audioTracks = localRenderer.srcObject!.getAudioTracks();
      if (audioTracks.isNotEmpty) {
        for (var track in audioTracks) {
          track.stop();
        }
      }

      final videoTracks = localRenderer.srcObject!.getVideoTracks();
      if (videoTracks.isNotEmpty) {
        for (var track in videoTracks) {
          track.stop();
        }
      }

      localRenderer.srcObject!.getAudioTracks().clear();
      localRenderer.srcObject!.getVideoTracks().clear();
    }

    await localRenderer.dispose();
  }

  Future<void> disposeRemoteRender() async {
    remoteRenderers.forEach((key, renderer) async {
      if (renderer.srcObject != null) {
        final audioTracks = renderer.srcObject!.getAudioTracks();
        if (audioTracks.isNotEmpty) {
          for (var track in audioTracks) {
            print('Stopping audio track for renderer $key');
            track.stop();
          }
        }

        final videoTracks = renderer.srcObject!.getVideoTracks();
        if (videoTracks.isNotEmpty) {
          for (var track in videoTracks) {
            print('Stopping video track for renderer $key');
            track.stop();
          }
        }

        renderer.srcObject!.getAudioTracks().clear();
        renderer.srcObject!.getVideoTracks().clear();
      } else {
        print('No srcObject found for renderer $key');
      }

      await renderer.dispose();
      print('Renderer $key disposed');
    });
  }

  @override
  void dispose() {
    disposeLocalRender();
    disposeRemoteRender();
    myPeer!.dispose();
    _delayedCheckFuture = Future.value();
    _timer?.cancel();
    super.dispose();
  }
}
