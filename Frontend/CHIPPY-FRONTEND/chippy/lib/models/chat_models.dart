class SendMessageRequest {
  final int orderId;
  final String receiverId;
  final String message;
  final String? attachmentPath;
  final String? attachmentType;

  SendMessageRequest({
    required this.orderId,
    required this.receiverId,
    required this.message,
    this.attachmentPath,
    this.attachmentType,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'receiverId': receiverId,
      'message': message,
      'attachmentPath': attachmentPath,
      'attachmentType': attachmentType,
    };
  }
}

class ChatMessageResponse {
  final int id;
  final int orderId;
  final String senderId;
  final String senderName;
  final String senderProfileImage;
  final String receiverId;
  final String receiverName;
  final String message;
  final bool isRead;
  final String? attachmentPath;
  final String? attachmentType;
  final DateTime createdAt;

  ChatMessageResponse({
    required this.id,
    required this.orderId,
    required this.senderId,
    required this.senderName,
    required this.senderProfileImage,
    required this.receiverId,
    required this.receiverName,
    required this.message,
    required this.isRead,
    this.attachmentPath,
    this.attachmentType,
    required this.createdAt,
  });

  factory ChatMessageResponse.fromJson(Map<String, dynamic> json) {
    return ChatMessageResponse(
      id: json['id'],
      orderId: json['orderId'],
      senderId: json['senderId'],
      senderName: json['senderName'],
      senderProfileImage: json['senderProfileImage'] ?? '',
      receiverId: json['receiverId'],
      receiverName: json['receiverName'],
      message: json['message'],
      isRead: json['isRead'] ?? false,
      attachmentPath: json['attachmentPath'],
      attachmentType: json['attachmentType'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class ChatConversationResponse {
  final int orderId;
  final String otherPartyId;
  final String otherPartyName;
  final String otherPartyProfileImage;
  final List<ChatMessageResponse> messages;
  final int unreadCount;
  final DateTime lastMessageAt;

  ChatConversationResponse({
    required this.orderId,
    required this.otherPartyId,
    required this.otherPartyName,
    required this.otherPartyProfileImage,
    required this.messages,
    required this.unreadCount,
    required this.lastMessageAt,
  });

  factory ChatConversationResponse.fromJson(Map<String, dynamic> json) {
    return ChatConversationResponse(
      orderId: json['orderId'],
      otherPartyId: json['otherPartyId'],
      otherPartyName: json['otherPartyName'],
      otherPartyProfileImage: json['otherPartyProfileImage'] ?? '',
      messages: (json['messages'] as List)
          .map((message) => ChatMessageResponse.fromJson(message))
          .toList(),
      unreadCount: json['unreadCount'] ?? 0,
      lastMessageAt: DateTime.parse(json['lastMessageAt']),
    );
  }
}

class MarkMessagesReadRequest {
  final int orderId;
  final String senderId;

  MarkMessagesReadRequest({
    required this.orderId,
    required this.senderId,
  });

  Map<String, dynamic> toJson() {
    return {
      'orderId': orderId,
      'senderId': senderId,
    };
  }
}

class UnreadCountResponse {
  final int unreadCount;

  UnreadCountResponse({
    required this.unreadCount,
  });

  factory UnreadCountResponse.fromJson(Map<String, dynamic> json) {
    return UnreadCountResponse(
      unreadCount: json['unreadCount'] ?? 0,
    );
  }
}
