enum ChatMessageType { text, audio, image, video, file, sticker }

enum MessageStatus { notSent, notView, viewed }

class ChatMessage {
  final String text;
  final ChatMessageType messageType;
  final MessageStatus messageStatus;
  final bool isSender;
  final String? filePath;
  final String? fileName;
  final int? fileSizeBytes;
  final int? audioDurationSeconds;

  ChatMessage({
    this.text = '',
    required this.messageType,
    required this.messageStatus,
    required this.isSender,
    this.filePath,
    this.fileName,
    this.fileSizeBytes,
    this.audioDurationSeconds,
  });

  Map<String, dynamic> toJson() => {
        'text': text,
        'messageType': messageType.name,
        'messageStatus': messageStatus.name,
        'isSender': isSender,
        'filePath': filePath,
        'fileName': fileName,
        'fileSizeBytes': fileSizeBytes,
        'audioDurationSeconds': audioDurationSeconds,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      text: (json['text'] as String?) ?? '',
      messageType: ChatMessageType.values.firstWhere(
        (e) => e.name == json['messageType'],
        orElse: () => ChatMessageType.text,
      ),
      messageStatus: MessageStatus.values.firstWhere(
        (e) => e.name == json['messageStatus'],
        orElse: () => MessageStatus.viewed,
      ),
      isSender: (json['isSender'] as bool?) ?? false,
      filePath: json['filePath'] as String?,
      fileName: json['fileName'] as String?,
      fileSizeBytes: json['fileSizeBytes'] as int?,
      audioDurationSeconds: json['audioDurationSeconds'] as int?,
    );
  }
}

List demeChatMessages = [
  ChatMessage(
    text: "Hi Sajol,",
    messageType: ChatMessageType.text,
    messageStatus: MessageStatus.viewed,
    isSender: false,
  ),
  ChatMessage(
    text: "Hello, How are you?",
    messageType: ChatMessageType.text,
    messageStatus: MessageStatus.viewed,
    isSender: true,
  ),
  ChatMessage(
    text: "",
    messageType: ChatMessageType.audio,
    messageStatus: MessageStatus.viewed,
    isSender: false,
  ),
  ChatMessage(
    text: "",
    messageType: ChatMessageType.video,
    messageStatus: MessageStatus.viewed,
    isSender: true,
  ),
  ChatMessage(
    text: "Error happend",
    messageType: ChatMessageType.text,
    messageStatus: MessageStatus.notSent,
    isSender: true,
  ),
  ChatMessage(
    text: "This looks great man!!",
    messageType: ChatMessageType.text,
    messageStatus: MessageStatus.viewed,
    isSender: false,
  ),
  ChatMessage(
    text: "Glad you like it",
    messageType: ChatMessageType.text,
    messageStatus: MessageStatus.notView,
    isSender: true,
  ),
];
