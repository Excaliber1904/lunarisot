<?php
/**
 * HOOK_TWIG: the contact functions for every template and database page (the trust pages in Admin > Pages use them):
 *   lunaris_email()    the support e-mail, '' while it is not set
 *   lunaris_contact()  the e-mail as a mailto: link, or "our support e-mail (coming before the launch)" (D-W14)
 *   lunaris_discord()  the Discord invite, '' while it is not set
 *   |lunaris_faq       an FAQ answer's marks and placeholders as HTML (lib/Faq.php)
 * From lib/Contact.php (each input's one place: deploy/OWNER-INPUTS.md). Runs inside MyAAC's Hook::execute ($twig).
 */
defined('MYAAC') or die('Direct access not allowed!');

require_once __DIR__ . '/../lib/bootstrap.php';

$twig->addFunction(new \Twig\TwigFunction('lunaris_email', static fn(): string => \LunarisSite\Contact::email()));
$twig->addFunction(new \Twig\TwigFunction('lunaris_contact', static fn(): string => \LunarisSite\Contact::emailHtml(), ['is_safe' => ['html']]));
$twig->addFunction(new \Twig\TwigFunction('lunaris_discord', static fn(): string => \LunarisSite\Contact::discord()));
// an FAQ answer: its few marks and placeholders as HTML, everything else as text (lib/Faq.php)
$twig->addFilter(new \Twig\TwigFilter('lunaris_faq', static fn($text): string => \LunarisSite\Faq::answer((string)$text), ['is_safe' => ['html']]));

return true;
