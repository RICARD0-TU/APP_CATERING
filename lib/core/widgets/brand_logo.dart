import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 72, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final Color logoColor = color ?? Theme.of(context).colorScheme.primary;

    return SvgPicture.asset(
      'assets/brand/mashas_catering_logo.svg',
      width: size,
      height: size,
      fit: BoxFit.contain,
      colorFilter: ColorFilter.mode(logoColor, BlendMode.srcIn),
      semanticsLabel: "Masha's Catering",
    );
  }
}

class BrandedAppBarTitle extends StatelessWidget {
  const BrandedAppBarTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final Color color =
        IconTheme.of(context).color ?? Theme.of(context).colorScheme.onPrimary;

    return Row(
      children: <Widget>[
        BrandLogo(size: 32, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
