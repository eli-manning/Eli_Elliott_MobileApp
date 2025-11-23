import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pubnub/pubnub.dart';

final chatControllerProvider =
    NotifierProvider<ChatController, Stream<dynamic>>(() {
  return ChatController();
});

class ChatController extends Notifier<Stream<dynamic>> {
  Subscription? _subscription;
  PubNub? pubnub;
  late String _uuid;
  late String _chatChannel;

  final List<Envelope> messageBuffer = [];


  @override
  Stream<dynamic> build() {
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });

    return const Stream.empty();
  }

  void initPubNub() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    _uuid = user.uid;

    pubnub = PubNub(
      defaultKeyset: Keyset(
        subscribeKey: 'sub-c-a992113e-d6f7-47b8-bd24-046000c801a3',
        publishKey: 'pub-c-d5f2873a-771c-4e08-b019-04240f09b4a6',
        uuid: UUID(_uuid),
      ),
    );
  }

  void joinGameChat(String gameId) {
  if (pubnub == null) initPubNub();

  _chatChannel = "chat-$gameId";

  _subscription = pubnub!.subscribe(channels: {_chatChannel});

  _subscription!.messages.listen((envelope) {
    messageBuffer.add(envelope);
    state = _subscription!.messages;
  });

  state = _subscription!.messages;
}


  Future<void> sendMessage(String text) async {
    if (pubnub == null) initPubNub();

    await pubnub!.publish(_chatChannel, {
      'sender': _uuid,
      'text': text,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }
}
  