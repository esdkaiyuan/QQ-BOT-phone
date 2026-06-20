/// OneBot User information model
class OneBotUser {
  final int userId;
  final String nickname;
  final String? card;
  final String? sex;
  final int? age;
  final String? area;

  OneBotUser({
    required this.userId,
    required this.nickname,
    this.card,
    this.sex,
    this.age,
    this.area,
  });

  String get displayName => card?.isNotEmpty == true ? card! : nickname;

  factory OneBotUser.fromJson(Map<String, dynamic> json) => OneBotUser(
        userId: json['user_id'] ?? 0,
        nickname: json['nickname'] ?? 'Unknown',
        card: json['card'],
        sex: json['sex'],
        age: json['age'],
        area: json['area'],
      );

  Map<String, dynamic> toJson() => {
        'user_id': userId,
        'nickname': nickname,
        'card': card,
        'sex': sex,
        'age': age,
        'area': area,
      };
}
