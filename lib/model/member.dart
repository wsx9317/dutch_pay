class Member {
  const Member({
    required this.name,
    required this.isDrinker,
  });

  final String name;
  final bool isDrinker;

  Member copyWith({
    String? name,
    bool? isDrinker,
  }) {
    return Member(
      name: name ?? this.name,
      isDrinker: isDrinker ?? this.isDrinker,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'isDrinker': isDrinker,
    };
  }

  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      name: json['name']?.toString() ?? '',
      isDrinker: json['isDrinker'] as bool? ?? false,
    );
  }
}
