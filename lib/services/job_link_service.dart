import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:html/parser.dart' as html;
import 'package:html/dom.dart';
import '../core/utils/job_description_parser.dart';
import '../core/constants/app_enums.dart';
import 'public_download.dart';

class JobLinkService {
  static Future<ParsedJobDescription> fetch(Uri url) async {
    final bytes = await PublicDownload.get(url, image: false);
    return compute(_parse, (url.toString(), bytes));
  }

  static ParsedJobDescription _parse((String, Uint8List) data) =>
      parsePage(data.$1, utf8.decode(data.$2, allowMalformed: true));

  static Map? _posting(dynamic data) {
    if (data is Map) {
      final type = data['@type'];
      if (type == 'JobPosting' ||
          (type is List && type.contains('JobPosting'))) {
        return data;
      }
      return _posting(data['@graph'] ??
          data['mainEntity'] ??
          data['itemListElement'] ??
          data['item']);
    }
    if (data is List) {
      for (final node in data) {
        final found = _posting(node);
        if (found != null) return found;
      }
    }
    return null;
  }

  static String _plain(Element? root, {bool includeAside = false}) {
    if (root == null) return '';
    const excluded = 'script,style,nav,footer,form,noscript,svg';
    for (final node in root.querySelectorAll(
        includeAside ? excluded : '$excluded,aside')) {
      node.remove();
    }
    for (final node
        in root.querySelectorAll('p,li,br,div,h1,h2,h3,h4,h5,h6,tr,section')) {
      node.append(Text('\n'));
    }
    return root.text
        .replaceAll(RegExp(r'[ \t]+'), ' ')
        .replaceAll(RegExp(r'\n\s*'), '\n')
        .trim();
  }

  static ParsedJobDescription parsePage(String url, String source) {
    final doc = html.parse(source);
    Map? job;
    for (final script
        in doc.querySelectorAll('script[type="application/ld+json"]')) {
      try {
        job = _posting(jsonDecode(script.text.trim()));
        if (job != null) break;
      } on FormatException {
        continue;
      }
    }
    String? clean(dynamic value) {
      if (value is! String || value.trim().isEmpty) return null;
      return html.parseFragment(value).text?.trim();
    }

    dynamic first(dynamic value) => value is List ? value.firstOrNull : value;
    String? meta(String name) => clean(doc
        .querySelector('meta[property="$name"],meta[name="$name"]')
        ?.attributes['content']);
    final org = first(job?['hiringOrganization']);
    final orgElement = doc.querySelector('[itemprop=hiringOrganization]');
    final orgDescriptionElement = orgElement?.querySelector('[itemprop=description]');
    final company = clean(org is Map ? org['name'] : org) ??
        clean(orgElement?.querySelector('[itemprop=name]')?.text) ??
        (orgDescriptionElement == null ? clean(orgElement?.text) : null);
    final orgDescription = org is Map ? org['description'] : null;
    final organizationAbout = JobDescriptionParser.normalizeCompanyAbout(
      orgDescription is String
          ? _plain(html.parse(orgDescription).body)
          : clean(orgDescriptionElement?.attributes['content']) ??
              _plain(orgDescriptionElement?.clone(true)),
    );
    final place = first(job?['jobLocation']);
    final address = place is Map ? place['address'] : place;
    final location = address is Map
        ? <String>{
            for (final key in [
              'streetAddress',
              'addressLocality',
              'addressRegion',
              'addressCountry'
            ])
              if (clean(address[key]) != null) clean(address[key])!
          }.join(', ')
        : clean(address);
    final salary = job?['baseSalary'];
    double? amount;
    if (salary is Map && salary['currency'] == 'IDR') {
      final value = salary['value'];
      final raw = value is Map ? value['minValue'] ?? value['value'] : value;
      if (value is! Map || [null, 'MONTH'].contains(value['unitText'])) {
        amount = double.tryParse('$raw');
      }
    }
    final heading = clean(job?['title']) ??
        clean(doc.querySelector('h1')?.text) ??
        meta('og:title') ??
        clean(doc.querySelector('title')?.text);
    if (job == null &&
        RegExp(r'captcha|access denied|just a moment|sign in|log in|not found|forbidden|verify you are',
                caseSensitive: false)
            .hasMatch(heading ?? '')) {
      throw const FormatException('Page unavailable');
    }
    final description = job?['description'];
    final body = description is String
        ? _plain(html.parse(description).body)
        : _plain((doc.querySelector('[itemprop=description],main,article') ??
                doc.body)?.clone(true));
    final type = first(job?['employmentType']);
    final text = [
      if (heading != null) heading.split(' | ').first,
      if (company != null) 'Company: $company',
      if (location != null && location.isNotEmpty) 'Location: $location',
      if (type is String) 'Employment type: $type',
      if (job?['jobLocationType'] == 'TELECOMMUTE') 'Work mode: remote',
      if (meta('description') != null) meta('description')!,
      body.length > 30000 ? body.substring(0, 30000) : body,
    ].join('\n');
    final parsed = JobDescriptionParser.parse(text);
    final title = clean(job?['title']) ?? parsed.positionTitle;
    final employer = company ?? parsed.companyName;
    if (title == null && employer == null) {
      throw const FormatException('Job information missing');
    }
    // Portals can render the employer card outside the JobPosting description.
    final companyAbout = organizationAbout ??
        JobDescriptionParser.extractCompanyAbout(
          body,
          companyName: employer,
        ) ??
        JobDescriptionParser.extractCompanyAbout(
          _plain(doc.body?.clone(true), includeAside: true),
          companyName: employer,
        );
    final link = JobDescriptionParser.parse(url);
    return ParsedJobDescription(
        jobUrl: url,
        jobPortal: link.jobPortal ?? JobPortal.website,
        companyName: employer,
        companyAbout: companyAbout,
        positionTitle: title,
        location: parsed.location,
        employmentType: parsed.employmentType,
        workSystem: parsed.workSystem,
        salaryExpectation: salary == null
            ? parsed.salaryExpectation
            : (amount != null && amount.isFinite && amount > 0 ? amount : null),
        notes: description is String && body.isNotEmpty ? body : parsed.notes);
  }
}
