<?php
/**
 * HOOK_TWIG: the contact functions for every template and database page (the trust pages in Admin > Pages use them):
 *   lunaris_email()    the support e-mail, '' while it is not set
 *   lunaris_contact()  the e-mail as a mailto: link, or "our support e-mail (coming before the launch)" (D-W14)
 *   lunaris_discord()  the Discord invite, '' while it is not set
 * From lib/Contact.php (each input's one place: deploy/OWNER-INPUTS.md). Runs inside MyAAC's Hook::execute ($twig).
 */
defined('MYAAC') or die('Direct access not allowed!');

require_once __DIR__ . '/../lib/bootstrap.php';

$twig->addFunction(new \Twig\TwigFunction('lunaris_email', static fn(): string => \LunarisSite\Contact::email()));
$twig->addFunction(new \Twig\TwigFunction('lunaris_contact', static fn(): string => \LunarisSite\Contact::emailHtml(), ['is_safe' => ['html']]));
$twig->addFunction(new \Twig\TwigFunction('lunaris_discord', static fn(): string => \LunarisSite\Contact::discord()));

return true;
