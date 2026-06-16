use strict;
use IO::Socket::INET;
use File::Basename;
use POSIX qw();

my $port = 3000;
my $root = dirname(__FILE__);

my %mime = (
  html => 'text/html; charset=utf-8',
  css  => 'text/css',
  js   => 'application/javascript',
  png  => 'image/png',
  jpg  => 'image/jpeg',
  jpeg => 'image/jpeg',
  gif  => 'image/gif',
  svg  => 'image/svg+xml',
  ico  => 'image/x-icon',
  mp4  => 'video/mp4',
  webm => 'video/webm',
  woff2=> 'font/woff2',
);

my $server = IO::Socket::INET->new(
  LocalPort => $port,
  Listen    => 10,
  ReuseAddr => 1,
  Proto     => 'tcp',
) or die "Cannot bind port $port: $!\n";

print "Server running at http://localhost:$port\n";

while (my $client = $server->accept) {
  $client->recv(my $request, 8192);
  my ($method, $path) = $request =~ /^(\w+)\s+([^\s]+)/;
  $path //= '/';
  $path =~ s/\?.*//;
  $path =~ s|//+|/|g;

  # Sanitise path
  $path = '/' if $path eq '';
  $path .= 'index.html' if $path =~ m{/$};

  my $file = $root . $path;
  $file =~ s|/|\\|g if $^O eq 'MSWin32';

  if (-f $file) {
    open my $fh, '<:raw', $file or do {
      $client->send("HTTP/1.0 403 Forbidden\r\nContent-Length: 9\r\n\r\nForbidden");
      close $client; next;
    };
    local $/;
    my $body = <$fh>;
    close $fh;
    my ($ext) = $file =~ /\.(\w+)$/;
    my $ct = $mime{lc($ext) // ''} // 'application/octet-stream';
    my $len = length($body);
    $client->send("HTTP/1.0 200 OK\r\nContent-Type: $ct\r\nContent-Length: $len\r\nAccess-Control-Allow-Origin: *\r\n\r\n");
    $client->send($body);
  } else {
    my $body = "Not Found: $path";
    $client->send("HTTP/1.0 404 Not Found\r\nContent-Length: " . length($body) . "\r\n\r\n$body");
  }
  close $client;
}
